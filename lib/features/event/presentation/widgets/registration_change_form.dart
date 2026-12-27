import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../data/models/event_models.dart';
import '../providers/event_providers.dart';

import '../../../../core/l10n/app_translator.dart';

enum RegistrationAction { modify, cancel, approve, reject }

Future<void> showChangeForm(
  BuildContext context,
  RegistrationModel registration,
  RegistrationAction action,
) async {
  final result = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ChangeForm(registration, action),
  );
  if (context.mounted && result != null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
  }
}

class _ChangeForm extends ConsumerStatefulWidget {
  const _ChangeForm(this.registration, this.action);
  final RegistrationModel registration;
  final RegistrationAction action;
  @override
  ConsumerState<_ChangeForm> createState() => _ChangeFormState();
}

class _ChangeFormState extends ConsumerState<_ChangeForm> {
  final form = GlobalKey<FormState>();
  late final r = widget.registration;
  late final action = widget.action;
  bool get review =>
      action == RegistrationAction.approve ||
      action == RegistrationAction.reject;
  int total = 0, veg = 0, savory = 0;
  String diet = '', transport = '', reason = '';
  String? error;
  bool busy = false;

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    form.currentState!.save();
    if (veg + savory > total) {
      setState(
        () =>
            error = appTr('Tổng số suất ăn không được vượt số người tham dự.'),
      );
      return;
    }
    final change = switch (action) {
      RegistrationAction.modify => RegistrationChange.modify(
        UpdateRegistrationRequestDto(
          totalAttendees: total,
          vegetarianMeals: veg,
          savoryMeals: savory,
          dietaryRequirements: diet,
          transportationNotes: transport,
        ),
        reason,
      ),
      RegistrationAction.cancel => RegistrationChange.cancel(reason),
      _ => RegistrationChange.review(
        action == RegistrationAction.approve,
        reason,
      ),
    };
    setState(() {
      busy = true;
      error = null;
    });
    final message = await ref
        .read(registrationActionProvider.notifier)
        .submitChange(r, change);
    if (!mounted) return;
    if (message != null) {
      setState(() {
        error = message;
        busy = false;
      });
      return;
    }
    Navigator.pop(
      context,
      review
          ? action == RegistrationAction.approve
                ? appTr('Đã duyệt yêu cầu.')
                : appTr('Đã từ chối yêu cầu.')
          : appTr('Đã gửi yêu cầu. Vui lòng chờ Ban tổ chức duyệt.'),
    );
  }

  Widget number(
    String label,
    int value,
    void Function(int) save, {
    int min = 0,
  }) => TextFormField(
    initialValue: value.toString(),
    keyboardType: TextInputType.number,
    decoration: InputDecoration(labelText: label),
    validator: (raw) {
      final n = int.tryParse(raw?.trim() ?? '', radix: 10);
      if (n != null && n > 2147483647) {
        return appTr('Số bạn nhập quá lớn. Vui lòng kiểm tra lại.');
      }
      if (n == null || n < min) {
        return min == 1
            ? appTr('Nhập số người tham dự, ít nhất 1 người.')
            : appTr('Nhập số nguyên từ 0 trở lên.');
      }
      return null;
    },
    onSaved: (v) => save(int.parse(v!.trim())),
  );

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);
    final event = ref.watch(eventDetailsProvider(r.eventId)).asData?.value;
    final allowed =
        event != null &&
        session.accountId.isNotEmpty &&
        (event.status == 'RegistrationOpen' ||
            event.status == 'RegistrationClosed') &&
        (review
            ? session.canOperateEvent(personnel: event.personnel)
            : session.memberId.isNotEmpty &&
                  session.memberId == r.representativeMemberId);
    final title = switch (action) {
      RegistrationAction.modify => appTr('Xin sửa đăng ký'),
      RegistrationAction.cancel => appTr('Xin hủy đăng ký'),
      RegistrationAction.approve => appTr('Duyệt yêu cầu'),
      RegistrationAction.reject => appTr('Từ chối yêu cầu'),
    };
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!allowed && !busy)
                  Text(
                    appTr(
                      'Chưa kiểm tra được quyền của bạn. Hãy mở lại sự kiện và thử lại.',
                    ),
                  )
                else ...[
                  if (action == RegistrationAction.modify) ...[
                    number(
                      appTr('Số người tham dự'),
                      r.totalAttendees,
                      (n) => total = n,
                      min: 1,
                    ),
                    number(
                      appTr('Số suất ăn chay'),
                      r.vegetarianMeals,
                      (n) => veg = n,
                    ),
                    number(
                      appTr('Số suất ăn mặn'),
                      r.savoryMeals,
                      (n) => savory = n,
                    ),
                    TextFormField(
                      initialValue: r.dietaryRequirements,
                      maxLength: 255,
                      decoration: InputDecoration(
                        labelText: appTr('Ghi chú ăn uống'),
                      ),
                      onSaved: (v) => diet = v!.trim(),
                    ),
                    TextFormField(
                      initialValue: r.transportationNotes,
                      maxLength: 255,
                      decoration: InputDecoration(
                        labelText: appTr('Phương tiện'),
                      ),
                      onSaved: (v) => transport = v!.trim(),
                    ),
                  ] else if (!review)
                    Text(
                      appTr(
                        'Bạn vẫn có tên trong danh sách cho đến khi Ban tổ chức đồng ý hủy.',
                      ),
                    )
                  else
                    Text(
                      [
                        r.representativeMemberName,
                        r.status == 'PendingCancellation'
                            ? appTr('Hủy đăng ký')
                            : appTr('Sửa đăng ký'),
                      ].join(' · '),
                    ),
                  if (action != RegistrationAction.approve)
                    TextFormField(
                      maxLines: 3,
                      minLines: 2,
                      maxLength: review ? 500 : 255,
                      decoration: InputDecoration(
                        labelText: review
                            ? appTr('Lý do từ chối *')
                            : appTr('Lý do *'),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? appTr('Vui lòng nhập lý do.')
                          : null,
                      onSaved: (v) => reason = v!.trim(),
                    ),
                ],
                if (busy) const LinearProgressIndicator(),
                if (error != null && allowed)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(appTr('Quay lại')),
          ),
          FilledButton(
            onPressed: busy || !allowed ? null : submit,
            child: Text(
              review
                  ? (action == RegistrationAction.approve
                        ? appTr('Xác nhận duyệt')
                        : appTr('Xác nhận từ chối'))
                  : appTr('Gửi yêu cầu'),
            ),
          ),
        ],
      ),
    );
  }
}
