import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/branch_models.dart';
import '../../data/models/member_demographics_models.dart';
import '../providers/genealogy_providers.dart';
import '../providers/member_demographics_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

class EditMemberDemographicsDialog extends ConsumerStatefulWidget {
  final bool contactOnly;
  final String memberId;
  final String branchId;
  final String branchName;
  final Future<void> Function()? onUpdated;
  const EditMemberDemographicsDialog({
    super.key,
    this.contactOnly = false,
    required this.memberId,
    required this.branchId,
    required this.branchName,
    this.onUpdated,
  });

  @override
  ConsumerState<EditMemberDemographicsDialog> createState() => _EditState();
}

class _EditState extends ConsumerState<EditMemberDemographicsDialog> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  late final Future<List<BranchMemberItem>> _freshMembers;

  @override
  void initState() {
    super.initState();
    // A form always awaits its own refresh, never initializes from retained AsyncData.
    _freshMembers = Future.microtask(() async {
      final list = await ref.refresh(
        branchMembersProvider(widget.branchId).future,
      );
      final matches = list.where((m) => m.memberId == widget.memberId);
      if (mounted &&
          matches.isNotEmpty &&
          (widget.contactOnly || !matches.first.isDateOfBirthRestricted)) {
        final member = matches.first;
        setState(() {
          _member = member;
          _phone.text = member.phone ?? '';
          _email.text = member.email ?? '';
          _name.text = member.fullName;
          _generation.text = member.generation.toString();
          _dob.text = member.dateOfBirth == null
              ? ''
              : DateFormat('dd/MM/yyyy').format(member.dateOfBirth!);
          _selectedParentMemberId = member.parentMemberId;
          _parentChanged = false;
          _branchMembers = list;
          _gender = {
            'male': 'Male',
            'female': 'Female',
            'other': 'Other',
          }[member.gender];
        });
      }
      return list;
    });
  }

  final _name = TextEditingController();
  final _generation = TextEditingController();
  final _dob = TextEditingController();
  BranchMemberItem? _member;
  List<BranchMemberItem> _branchMembers = const [];
  String? _gender;
  String? _selectedParentMemberId;
  bool _parentChanged = false;
  String? _error;
  bool _busy = false;
  bool _saved = false;
  Map<String, String> _fields = {};

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    _name.dispose();
    _generation.dispose();
    _dob.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(memberDemographicsProvider.notifier)
          .refresh(widget.branchId);
      await widget.onUpdated?.call();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = appTr('Đã lưu thông tin. Hãy tải lại để xem thay đổi.'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _fields = {});
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final notifier = ref.read(memberDemographicsProvider.notifier);
      if (widget.contactOnly) {
        await notifier.saveContact(
          widget.memberId,
          widget.branchId,
          MemberContactRequest(phoneNumber: _phone.text, email: _email.text),
        );
      } else {
        await ref
            .read(memberDemographicsProvider.notifier)
            .save(
              widget.memberId,
              MemberDemographicsRequest(
                fullName: _name.text,
                dateOfBirth: _dob.text.trim().isEmpty
                    ? null
                    : DateFormat('dd/MM/yyyy').parseStrict(_dob.text.trim()),
                gender: _gender!,
                generation: int.parse(_generation.text),
                parentMemberId: _selectedParentMemberId,
                includeParentMemberId: _parentChanged,
              ),
              branchId: widget.branchId,
            );
      }
      if (!mounted) {
        return;
      }
      setState(() => _saved = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is DemographicsException
              ? error.message
              : appTr('Chưa lưu được thông tin. Vui lòng thử lại.');
          if (error is DemographicsException) _fields = error.fields;
          _busy = false;
        });
      }
      return;
    }
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (_member == null) {
      content = FutureBuilder<List<BranchMemberItem>>(
        future: _freshMembers,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Text(
              appTr(
                'Không tải được hồ sơ mới nhất. Đóng và mở lại để thử lại.',
              ),
            );
          }
          final list = snapshot.data ?? const <BranchMemberItem>[];
          final matches = list.where((m) => m.memberId == widget.memberId);
          if (matches.isEmpty) {
            return Text(appTr('Thành viên không còn thuộc nhánh này.'));
          }
          final member = matches.first;
          if (!widget.contactOnly && member.isDateOfBirthRestricted) {
            return Text(
              appTr('Bạn không có quyền sửa thông tin của thành viên này.'),
            );
          }
          return _fieldsForm();
        },
      );
    } else {
      content = _fieldsForm();
    }
    return PopScope(
      canPop: !_busy,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.contactOnly
                      ? appTr('Chỉnh sửa liên lạc')
                      : appTr('Sửa thông tin thành viên'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Text(appTr('Mã thành viên: ${widget.memberId}')),
                Text(appTr('Nhánh: ${widget.branchName}')),
                const SizedBox(height: 16),
                content,
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(_saved),
                      child: Text(_saved ? appTr('Đóng') : appTr('Hủy')),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _busy || _member == null
                          ? null
                          : (_saved ? _refresh : _save),
                      child: Text(
                        _busy
                            ? appTr('Đang xử lý…')
                            : (_saved ? appTr('Tải lại') : appTr('Lưu')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldsForm() => Form(
    key: _form,
    child: Column(
      children: [
        if (widget.contactOnly) ...[
          Text(
            appTr(
              'Với hồ sơ đã có tài khoản, thay đổi liên lạc cũng thay đổi số điện thoại/email đăng nhập.',
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            enabled: !_busy && !_saved,
            decoration: InputDecoration(labelText: appTr('Số điện thoại')),
            keyboardType: TextInputType.phone,
            validator: (v) =>
                v == null ||
                    v.trim().isEmpty ||
                    RegExp(r'^0[35789][0-9]{8}$').hasMatch(v.trim())
                ? null
                : appTr('Nhập số điện thoại Việt Nam hợp lệ'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            enabled: !_busy && !_saved,
            decoration: const InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
            validator: (v) =>
                v == null ||
                    v.trim().isEmpty ||
                    (v.trim().length <= 100 &&
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(v.trim()))
                ? null
                : appTr('Nhập email hợp lệ'),
          ),
        ] else ...[
          TextFormField(
            controller: _name,
            enabled: !_busy && !_saved,
            decoration: InputDecoration(
              labelText: appTr('Họ tên'),
              errorText: _fields['fullName'],
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty || v.trim().length > 100
                ? appTr('Nhập họ tên từ 1 đến 100 ký tự')
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _dob,
            enabled: !_busy && !_saved,
            keyboardType: TextInputType.datetime,
            decoration: InputDecoration(
              labelText: appTr('Ngày sinh (không bắt buộc)'),
              hintText: '15/08/1990',
              errorText: _fields['dateOfBirth'],
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              try {
                final date = DateFormat('dd/MM/yyyy').parseStrict(v.trim());
                if (date.isAfter(DateTime.now())) {
                  return appTr('Ngày sinh không được sau hôm nay.');
                }
                if (_member?.deathDate != null &&
                    date.isAfter(_member!.deathDate!)) {
                  return appTr('Ngày sinh không được sau ngày mất');
                }
                return null;
              } catch (_) {
                return appTr('Nhập ngày sinh theo mẫu 15/08/1990.');
              }
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
            borderRadius: AppTheme.dropdownBorderRadius,
            dropdownColor: AppColors.surface,
            style: AppTheme.dropdownTextStyle,
            icon: AppTheme.dropdownIcon,
            initialValue: _gender,
            decoration: InputDecoration(
              labelText: appTr('Giới tính'),
              errorText: _fields['gender'],
            ),
            items: [
              DropdownMenuItem(value: 'Male', child: Text(appTr('Nam'))),
              DropdownMenuItem(value: 'Female', child: Text(appTr('Nữ'))),
              DropdownMenuItem(value: 'Other', child: Text(appTr('Khác'))),
            ],
            onChanged: _busy || _saved
                ? null
                : (v) => setState(() => _gender = v),
            validator: (v) => v == null ? appTr('Chọn giới tính') : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _generation,
            enabled: !_busy && !_saved,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: appTr('Đời thứ'),
              errorText: _fields['generation'],
            ),
            validator: (v) {
              final generation = int.tryParse(v ?? '');
              if (generation == null ||
                  generation < 1 ||
                  generation > 2147483647) {
                return appTr('Nhập đời thứ bằng số nguyên từ 1 trở lên.');
              }
              int? branchGeneration(BranchTreeNodeDto node) {
                if (node.branchId == widget.branchId) {
                  return node.generationLevel;
                }
                for (final child in node.children) {
                  final found = branchGeneration(child);
                  if (found != null) return found;
                }
                return null;
              }

              final tree = ref.read(branchTreeProvider).value;
              final minimum = tree == null ? 1 : branchGeneration(tree) ?? 1;
              return generation < minimum
                  ? appTrArgs('Nhập đời thứ từ {min} trở lên.', {
                      'min': minimum.toString(),
                    })
                  : null;
            },
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (context) {
              final parentOptions =
                  _branchMembers
                      .where((m) => m.memberId != widget.memberId)
                      .toList()
                    ..sort((a, b) {
                      final genCmp = a.generation.compareTo(b.generation);
                      return genCmp != 0
                          ? genCmp
                          : a.fullName.compareTo(b.fullName);
                    });
              final effectiveValue =
                  parentOptions.any(
                    (m) => m.memberId == _selectedParentMemberId,
                  )
                  ? _selectedParentMemberId
                  : null;
              return DropdownButtonFormField<String?>(
                menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                borderRadius: AppTheme.dropdownBorderRadius,
                dropdownColor: AppColors.surface,
                style: AppTheme.dropdownTextStyle,
                icon: AppTheme.dropdownIcon,
                isExpanded: true,
                initialValue: effectiveValue,
                decoration: InputDecoration(
                  labelText: appTr('Cha hoặc mẹ (không bắt buộc)'),
                  errorText: _fields['parentMemberId'],
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(appTr('Chưa chọn cha mẹ')),
                  ),
                  ...parentOptions.map(
                    (m) => DropdownMenuItem<String?>(
                      value: m.memberId,
                      child: Text(
                        appTr('${m.fullName} (Đời ${m.generation})'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: _busy || _saved
                    ? null
                    : (val) {
                        setState(() {
                          _selectedParentMemberId = val;
                          _parentChanged = true;
                          if (val != null) {
                            final parent = parentOptions.firstWhere(
                              (m) => m.memberId == val,
                              orElse: () => parentOptions.first,
                            );
                            _generation.text = '${parent.generation + 1}';
                          }
                        });
                      },
              );
            },
          ),
        ],
      ],
    ),
  );
}
