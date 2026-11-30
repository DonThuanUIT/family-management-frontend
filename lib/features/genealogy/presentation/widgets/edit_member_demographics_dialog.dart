import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/branch_models.dart';
import '../../data/models/member_demographics_models.dart';
import '../providers/genealogy_providers.dart';
import '../providers/member_demographics_provider.dart';

class EditMemberDemographicsDialog extends ConsumerStatefulWidget {
  final String memberId;
  final String branchId;
  final String branchName;
  final Future<void> Function()? onUpdated;
  const EditMemberDemographicsDialog({
    super.key,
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
  final _name = TextEditingController();
  final _generation = TextEditingController();
  final _dob = TextEditingController();
  BranchMemberItem? _member;
  String? _gender;
  String? _error;
  bool _busy = false;
  bool _saved = false;
  Map<String, String> _fields = {};

  @override
  void dispose() {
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
          () => _error = 'Đã lưu, chưa tải lại được dữ liệu. Vui lòng tải lại.',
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
            ),
          );
      if (!mounted) {
        return;
      }
      setState(() => _saved = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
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
    final members = ref.watch(branchMembersProvider(widget.branchId));
    Widget content;
    if (_member == null) {
      content = members.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Không tải được thông tin thành viên'),
            TextButton(
              onPressed: () =>
                  ref.invalidate(branchMembersProvider(widget.branchId)),
              child: const Text('Thử lại'),
            ),
          ],
        ),
        data: (list) {
          final matches = list.where((m) => m.memberId == widget.memberId);
          if (matches.isEmpty) {
            return const Text('Thành viên không còn thuộc nhánh này.');
          }
          final member = matches.first;
          if (member.isDateOfBirthRestricted) {
            return const Text(
              'Không đủ quyền đọc dữ liệu nhân khẩu để chỉnh sửa.',
            );
          }
          _member = member;
          _name.text = member.fullName;
          _generation.text = member.generation.toString();
          _dob.text = member.dateOfBirth == null
              ? ''
              : DateFormat('dd/MM/yyyy').format(member.dateOfBirth!);
          _gender = {
            'male': 'Male',
            'female': 'Female',
            'other': 'Other',
          }[member.gender];
          return _fieldsForm();
        },
      );
    } else {
      content = _fieldsForm();
    }
    return Material(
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
                'Chỉnh sửa nhân khẩu',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text('Mã thành viên: ${widget.memberId}'),
              Text('Nhánh: ${widget.branchName}'),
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
                    child: Text(_saved ? 'Đóng' : 'Hủy'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _busy || _member == null
                        ? null
                        : (_saved ? _refresh : _save),
                    child: Text(
                      _busy ? 'Đang xử lý…' : (_saved ? 'Tải lại' : 'Lưu'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldsForm() => Form(
    key: _form,
    child: Column(
      children: [
        TextFormField(
          controller: _name,
          enabled: !_busy && !_saved,
          decoration: InputDecoration(
            labelText: 'Họ tên',
            errorText: _fields['fullName'],
          ),
          validator: (v) =>
              v == null || v.trim().isEmpty || v.trim().length > 100
              ? 'Nhập họ tên từ 1 đến 100 ký tự'
              : null,
        ),
        TextFormField(
          controller: _dob,
          enabled: !_busy && !_saved,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(
            labelText: 'Ngày sinh (dd/MM/yyyy, có thể để trống)',
            errorText: _fields['dateOfBirth'],
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return null;
            try {
              final date = DateFormat('dd/MM/yyyy').parseStrict(v.trim());
              if (date.isAfter(DateTime.now())) {
                return 'Ngày sinh không được ở tương lai';
              }
              if (_member?.deathDate != null &&
                  date.isAfter(_member!.deathDate!)) {
                return 'Ngày sinh không được sau ngày mất';
              }
              return null;
            } catch (_) {
              return 'Ngày sinh không hợp lệ';
            }
          },
        ),
        DropdownButtonFormField<String>(
          initialValue: _gender,
          decoration: InputDecoration(
            labelText: 'Giới tính',
            errorText: _fields['gender'],
          ),
          items: const [
            DropdownMenuItem(value: 'Male', child: Text('Nam')),
            DropdownMenuItem(value: 'Female', child: Text('Nữ')),
            DropdownMenuItem(value: 'Other', child: Text('Khác')),
          ],
          onChanged: _busy || _saved
              ? null
              : (v) => setState(() => _gender = v),
          validator: (v) => v == null ? 'Chọn giới tính' : null,
        ),
        TextFormField(
          controller: _generation,
          enabled: !_busy && !_saved,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Đời',
            errorText: _fields['generation'],
          ),
          validator: (v) {
            final generation = int.tryParse(v ?? '');
            if (generation == null ||
                generation < 1 ||
                generation > 2147483647) {
              return 'Đời phải là số nguyên hợp lệ từ 1 trở lên';
            }
            int? branchGeneration(BranchTreeNodeDto node) {
              if (node.branchId == widget.branchId) return node.generationLevel;
              for (final child in node.children) {
                final found = branchGeneration(child);
                if (found != null) return found;
              }
              return null;
            }

            final tree = ref.read(branchTreeProvider).value;
            final minimum = tree == null ? 1 : branchGeneration(tree) ?? 1;
            return generation < minimum
                ? 'Đời không được nhỏ hơn đời nhánh ($minimum)'
                : null;
          },
        ),
      ],
    ),
  );
}
