import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/event_models.dart';
import '../providers/event_providers.dart';
import '../../../../core/security/rbac_models.dart';
import 'registration_change_form.dart';
import 'registration_review_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khu vực hiển thị, chỉnh sửa và hủy đăng ký tham dự của hộ gia đình (US-41).
/// Tự động khóa nút 'Sửa đăng ký' & 'Hủy đăng ký' và hiển thị hướng dẫn
/// liên hệ trực tiếp Ban tổ chức khi sự kiện đã chuyển sang trạng thái chốt danh sách.
class EventRegistrationSection extends ConsumerStatefulWidget {
  final EventModel event;

  const EventRegistrationSection({super.key, required this.event});

  @override
  ConsumerState<EventRegistrationSection> createState() =>
      _EventRegistrationSectionState();
}

class _EventRegistrationSectionState
    extends ConsumerState<EventRegistrationSection> {
  static const _maxDeadlineTimerDelay = Duration(days: 1);

  Timer? _deadlineTimer;
  EventModel get event => widget.event;

  @override
  void dispose() {
    _deadlineTimer?.cancel();
    super.dispose();
  }

  void _scheduleDeadlineTimer(DateTime? deadline) {
    _deadlineTimer?.cancel();
    if (deadline == null) return;
    final remaining = deadline.difference(DateTime.now());
    if (remaining <= Duration.zero) return;
    // Cap delay to avoid 32-bit signed setTimeout overflow (~24.8 days) on Web.
    final delay = remaining > _maxDeadlineTimerDelay
        ? _maxDeadlineTimerDelay
        : remaining;
    _deadlineTimer = Timer(delay, () {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentEventAsync = ref.watch(eventDetailsProvider(event.eventId));
    final currentEvent = currentEventAsync.asData?.value ?? event;
    _scheduleDeadlineTimer(currentEvent.registrationDeadline);
    final registrationAsync = ref.watch(myRegistrationProvider(event.eventId));
    final session = ref.watch(dualRbacSessionProvider);
    final actionState = ref.watch(registrationActionProvider);
    final isSubmitting = actionState.isLoading;
    final isRegistrationOpen = currentEvent.status == 'RegistrationOpen';
    final isRegistrationClosed = currentEvent.status == 'RegistrationClosed';
    final isDeadlinePassed = currentEvent.isRegistrationDeadlinePassed;
    final isCapacityFull = currentEvent.isCapacityFull;
    final canRegisterNew =
        isRegistrationOpen && !isDeadlinePassed && !isCapacityFull;
    final canModifyExisting = isRegistrationOpen && !isDeadlinePassed;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.how_to_reg, size: 17, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  appTr('Đăng ký tham dự của gia đình'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (isSubmitting)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          if (currentEvent.registrationDeadline != null ||
              currentEvent.maxCapacity != null) ...[
            const SizedBox(height: 8),
            _RegistrationDeadlineCapacityBanner(event: currentEvent),
          ],
          if (currentEventAsync.hasError) ...[
            Text(appTr('Chưa tải được hạn đăng ký và số chỗ mới nhất.')),
            TextButton(
              onPressed: () =>
                  ref.invalidate(eventDetailsProvider(event.eventId)),
              child: Text(appTr('Tải lại thông tin sự kiện')),
            ),
          ],
          const SizedBox(height: 8),
          registrationAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
            error: (error, _) => Text(
              error is Failure && error is! ServerFailure
                  ? error.message
                  : appTr(
                      'Không tải được trạng thái đăng ký. Vui lòng thử lại.',
                    ),
              style: const TextStyle(fontSize: 12, color: AppColors.danger),
            ),
            data: (registration) {
              if (registration == null || registration.isCancelled) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      registration?.isCancelled == true
                          ? appTr('Đăng ký trước của gia đình bạn đã bị hủy.')
                          : appTr('Gia đình bạn chưa đăng ký tham dự.'),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (isRegistrationOpen) ...[
                      if (isDeadlinePassed)
                        _buildWarningBanner(
                          appTr(
                            'Đã hết hạn đăng ký tham dự sự kiện. Vui lòng liên hệ Ban tổ chức.',
                          ),
                        )
                      else if (isCapacityFull)
                        _buildWarningBanner(
                          appTrArgs('Sự kiện đã đủ {count} người tham dự.', {
                            'count': currentEvent.maxCapacity.toString(),
                          }),
                        ),
                      if (isDeadlinePassed || isCapacityFull)
                        const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: (canRegisterNew && !isSubmitting)
                            ? () => _openRegisterDialog(context, ref)
                            : null,
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: Text(
                          isDeadlinePassed
                              ? appTr('Đã hết hạn')
                              : isCapacityFull
                              ? appTr('Đã đủ người')
                              : appTr('Đăng ký tham dự'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                        ),
                      ),
                    ] else
                      _buildClosedNotice(isRegistrationClosed),
                  ],
                );
              }

              final canRequest =
                  currentEventAsync.asData != null &&
                  (isRegistrationClosed ||
                      (isRegistrationOpen && isDeadlinePassed)) &&
                  registration.status == 'Confirmed' &&
                  session.accountId.isNotEmpty &&
                  session.memberId.isNotEmpty &&
                  registration.representativeMemberId == session.memberId;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    appTr('Số người tham dự: ${registration.totalAttendees} ') +
                        appTr(
                          '(Chay: ${registration.vegetarianMeals}, Mặn: ${registration.savoryMeals})',
                        ),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  if (registration.transportationNotes != null &&
                      registration.transportationNotes!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      appTr('Phương tiện: ${registration.transportationNotes}'),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                  if (registration.rejectionReason?.isNotEmpty == true)
                    Text(
                      appTr(
                        'Yêu cầu bị từ chối: ${registration.rejectionReason}',
                      ),
                    )
                  else if (registration.reviewedAt != null &&
                      !registration.pending)
                    Text(appTr('Đã duyệt yêu cầu.')),
                  if (registration.pending)
                    Text(
                      registration.status == 'PendingCancellation'
                          ? appTr('Đang chờ Ban tổ chức duyệt yêu cầu hủy')
                          : appTr('Đang chờ Ban tổ chức duyệt thay đổi'),
                    )
                  else if (canRequest) ...[
                    Text(
                      appTr(
                        'Đã hết thời gian tự sửa hoặc hủy đăng ký. Bạn có thể gửi yêu cầu để Ban tổ chức duyệt.',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: isSubmitting
                          ? null
                          : () => showChangeForm(
                              context,
                              registration,
                              RegistrationAction.modify,
                            ),
                      child: Text(appTr('Xin sửa đăng ký')),
                    ),
                    TextButton(
                      onPressed: isSubmitting
                          ? null
                          : () => showChangeForm(
                              context,
                              registration,
                              RegistrationAction.cancel,
                            ),
                      child: Text(appTr('Xin hủy đăng ký')),
                    ),
                  ] else if (!isRegistrationOpen) ...[
                    const SizedBox(height: 8),
                    _buildClosedNotice(isRegistrationClosed),
                  ] else if (isDeadlinePassed) ...[
                    const SizedBox(height: 8),
                    _buildWarningBanner(
                      appTr(
                        'Đã hết hạn chỉnh sửa hoặc hủy đăng ký. Vui lòng liên hệ Ban tổ chức.',
                      ),
                    ),
                  ],
                  if (!canRequest && !registration.pending) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: (canModifyExisting && !isSubmitting)
                                ? () => _openEditDialog(
                                    context,
                                    ref,
                                    registration,
                                  )
                                : null,
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: Text(
                              appTr('Sửa đăng ký'),
                              style: TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: BorderSide(
                                color: canModifyExisting
                                    ? AppColors.primary
                                    : AppColors.borderStrong,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: (canModifyExisting && !isSubmitting)
                                ? () =>
                                      _confirmCancel(context, ref, registration)
                                : null,
                            icon: const Icon(Icons.cancel_outlined, size: 15),
                            label: Text(
                              appTr('Hủy đăng ký'),
                              style: TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: BorderSide(
                                color: canModifyExisting
                                    ? AppColors.danger
                                    : AppColors.borderStrong,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
          if (currentEventAsync.asData != null &&
              canReviewRegistration(session, currentEvent))
            OutlinedButton.icon(
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(appTr('Yêu cầu thay đổi đăng ký')),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => RegistrationReviewDialog(currentEvent.eventId),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWarningBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.danger.withAlpha(110)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.event_busy_outlined,
            size: 16,
            color: AppColors.danger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11.5,
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClosedNotice(bool isRegistrationClosed) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.amber.withAlpha(110)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_clock, size: 16, color: AppColors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isRegistrationClosed
                  ? appTr(
                      'Danh sách tham dự đã chốt. Nếu cần sửa hoặc hủy đăng ký, hãy liên hệ Ban tổ chức.',
                    )
                  : appTr(
                      'Hiện chưa thể đăng ký cho sự kiện này. Hãy liên hệ Ban tổ chức nếu cần hỗ trợ.',
                    ),
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11.5,
                color: AppColors.amber,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openRegisterDialog(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<_RegistrationFormValue>(
      context: context,
      builder: (_) => _RegistrationFormDialog(
        title: appTr('Đăng ký tham dự'),
        confirmLabel: appTr('Xác nhận đăng ký'),
      ),
    );
    if (result == null || !context.mounted) return;

    final error = await ref
        .read(registrationActionProvider.notifier)
        .registerAttendees(
          eventId: event.eventId,
          request: RegisterAttendeesRequestDto(
            totalAttendees: result.totalAttendees,
            vegetarianMeals: result.vegetarianMeals,
            savoryMeals: result.savoryMeals,
            dietaryRequirements: result.dietaryRequirements,
            transportationNotes: result.transportationNotes,
          ),
        );
    if (!context.mounted) return;
    _showResultSnackBar(
      context,
      error: error,
      successMessage: appTr('Đã đăng ký tham dự.'),
    );
  }

  Future<void> _openEditDialog(
    BuildContext context,
    WidgetRef ref,
    RegistrationModel registration,
  ) async {
    final result = await showDialog<_RegistrationFormValue>(
      context: context,
      builder: (_) => _RegistrationFormDialog(
        title: appTr('Sửa đăng ký'),
        confirmLabel: appTr('Lưu thay đổi'),
        initialTotal: registration.totalAttendees,
        initialVeg: registration.vegetarianMeals,
        initialSavory: registration.savoryMeals,
        initialDietary: registration.dietaryRequirements,
        initialTransport: registration.transportationNotes,
      ),
    );
    if (result == null || !context.mounted) return;

    final error = await ref
        .read(registrationActionProvider.notifier)
        .updateRegistration(
          eventId: event.eventId,
          registrationId: registration.registrationId,
          request: UpdateRegistrationRequestDto(
            totalAttendees: result.totalAttendees,
            vegetarianMeals: result.vegetarianMeals,
            savoryMeals: result.savoryMeals,
            dietaryRequirements: result.dietaryRequirements,
            transportationNotes: result.transportationNotes,
          ),
        );
    if (!context.mounted) return;
    _showResultSnackBar(
      context,
      error: error,
      successMessage: appTr('Đã lưu thay đổi đăng ký.'),
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    RegistrationModel registration,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appTr('Xác nhận hủy đăng ký')),
        content: Text(
          appTr('Nếu hủy, gia đình bạn sẽ không còn trong danh sách tham dự.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appTr('Đóng')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(appTr('Hủy đăng ký')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final error = await ref
        .read(registrationActionProvider.notifier)
        .cancelRegistration(
          eventId: event.eventId,
          registrationId: registration.registrationId,
        );
    if (!context.mounted) return;
    _showResultSnackBar(
      context,
      error: error,
      successMessage: appTr('Đã hủy đăng ký tham dự.'),
    );
  }

  static void _showResultSnackBar(
    BuildContext context, {
    required String? error,
    required String successMessage,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? successMessage),
        backgroundColor: error != null ? AppColors.danger : AppColors.emerald,
      ),
    );
  }
}

class _RegistrationFormValue {
  final int totalAttendees;
  final int vegetarianMeals;
  final int savoryMeals;
  final String? dietaryRequirements;
  final String? transportationNotes;

  const _RegistrationFormValue({
    required this.totalAttendees,
    required this.vegetarianMeals,
    required this.savoryMeals,
    this.dietaryRequirements,
    this.transportationNotes,
  });
}

class _RegistrationFormDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final int initialTotal;
  final int initialVeg;
  final int initialSavory;
  final String? initialDietary;
  final String? initialTransport;

  const _RegistrationFormDialog({
    required this.title,
    required this.confirmLabel,
    this.initialTotal = 1,
    this.initialVeg = 0,
    this.initialSavory = 1,
    this.initialDietary,
    this.initialTransport,
  });

  @override
  State<_RegistrationFormDialog> createState() =>
      _RegistrationFormDialogState();
}

class _RegistrationFormDialogState extends State<_RegistrationFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _totalCtrl;
  late final TextEditingController _vegCtrl;
  late final TextEditingController _savoryCtrl;
  late final TextEditingController _dietaryCtrl;
  late final TextEditingController _transportCtrl;
  String? _mealError;

  @override
  void initState() {
    super.initState();
    _totalCtrl = TextEditingController(text: '${widget.initialTotal}');
    _vegCtrl = TextEditingController(text: '${widget.initialVeg}');
    _savoryCtrl = TextEditingController(text: '${widget.initialSavory}');
    _dietaryCtrl = TextEditingController(text: widget.initialDietary ?? '');
    _transportCtrl = TextEditingController(text: widget.initialTransport ?? '');
  }

  @override
  void dispose() {
    _totalCtrl.dispose();
    _vegCtrl.dispose();
    _savoryCtrl.dispose();
    _dietaryCtrl.dispose();
    _transportCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final total = int.parse(_totalCtrl.text.trim());
    final veg = int.tryParse(_vegCtrl.text.trim()) ?? 0;
    final savory = int.tryParse(_savoryCtrl.text.trim()) ?? 0;
    if (veg + savory > total) {
      setState(() {
        _mealError = appTrArgs(
          'Bạn đăng ký {people} người nhưng đã chọn {meals} suất ăn. Vui lòng giảm số suất ăn.',
          {'people': total.toString(), 'meals': (veg + savory).toString()},
        );
      });
      return;
    }
    Navigator.pop(
      context,
      _RegistrationFormValue(
        totalAttendees: total,
        vegetarianMeals: veg,
        savoryMeals: savory,
        dietaryRequirements: _dietaryCtrl.text,
        transportationNotes: _transportCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _totalCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: appTr('Số người tham dự *'),
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n < 1) {
                    return appTr('Nhập số người tham dự, ít nhất 1 người.');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _vegCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: appTr('Số suất ăn chay'),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '0');
                        if (n == null || n < 0) {
                          return appTr('Nhập số nguyên từ 0 trở lên.');
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _savoryCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: appTr('Số suất ăn mặn'),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '0');
                        if (n == null || n < 0) {
                          return appTr('Nhập số nguyên từ 0 trở lên.');
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _transportCtrl,
                decoration: InputDecoration(
                  labelText: appTr('Gia đình bạn đi bằng gì?'),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _dietaryCtrl,
                decoration: InputDecoration(
                  labelText: appTr('Yêu cầu về ăn uống hoặc dị ứng'),
                  border: OutlineInputBorder(),
                ),
              ),
              if (_mealError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _mealError!,
                  style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(appTr('Hủy')),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Hiển thị bộ đếm ngược thời gian đến hạn chót đăng ký và số chỗ còn lại (US-43).
class _RegistrationDeadlineCapacityBanner extends StatefulWidget {
  final EventModel event;

  const _RegistrationDeadlineCapacityBanner({required this.event});

  @override
  State<_RegistrationDeadlineCapacityBanner> createState() =>
      _RegistrationDeadlineCapacityBannerState();
}

class _RegistrationDeadlineCapacityBannerState
    extends State<_RegistrationDeadlineCapacityBanner> {
  Timer? _timer;
  late Duration _remainingTime;

  @override
  void initState() {
    super.initState();
    _syncRemainingTime();
    if (widget.event.registrationDeadline != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(_syncRemainingTime);
        }
      });
    }
  }

  @override
  void didUpdateWidget(
    covariant _RegistrationDeadlineCapacityBanner oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.event.registrationDeadline !=
        widget.event.registrationDeadline) {
      _syncRemainingTime();
    }
  }

  void _syncRemainingTime() {
    final deadline = widget.event.registrationDeadline;
    if (deadline == null) {
      _remainingTime = Duration.zero;
      return;
    }
    final diff = deadline.difference(DateTime.now());
    _remainingTime = diff.isNegative ? Duration.zero : diff;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatCountdown(Duration d) {
    if (d <= Duration.zero) return appTr('Đã hết hạn đăng ký');
    final days = d.inDays;
    final hours = (d.inHours % 24).toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    if (days > 0) {
      return appTr('$days ngày $hours:$minutes:$seconds');
    }
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final deadline = widget.event.registrationDeadline;
    final maxCap = widget.event.maxCapacity;
    final remainingSlots = widget.event.effectiveRemainingSlots;
    final isExpired = deadline != null && _remainingTime <= Duration.zero;
    final isFull = maxCap != null && (remainingSlots ?? 0) <= 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: (isExpired || isFull)
            ? AppColors.dangerSoft
            : AppColors.goldSoft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: (isExpired || isFull)
              ? AppColors.danger.withAlpha(110)
              : AppColors.gold.withAlpha(110),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (deadline != null)
            Row(
              key: const Key('registration_countdown_row'),
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 15,
                  color: isExpired ? AppColors.danger : AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isExpired
                        ? appTr('Đã hết hạn đăng ký')
                        : appTr('Còn lại: ${_formatCountdown(_remainingTime)}'),
                    style: AppTypography.mono(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isExpired
                          ? AppColors.danger
                          : AppColors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          if (deadline != null && maxCap != null) const SizedBox(height: 5),
          if (maxCap != null)
            Row(
              key: const Key('registration_remaining_slots_row'),
              children: [
                Icon(
                  Icons.event_seat_outlined,
                  size: 15,
                  color: isFull ? AppColors.danger : AppColors.emerald,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isFull
                        ? appTr('Đã hết chỗ')
                        : appTrArgs('Còn {left} trong tổng số {total} chỗ.', {
                            'left': remainingSlots.toString(),
                            'total': maxCap.toString(),
                          }),
                    style: AppTypography.mono(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isFull ? AppColors.danger : AppColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
