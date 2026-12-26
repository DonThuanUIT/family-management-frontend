import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/auth_remote_datasource.dart';

import '../../../../core/l10n/app_translator.dart';

class PasswordRecoveryIssueDialog extends ConsumerStatefulWidget {
  const PasswordRecoveryIssueDialog({super.key});

  @override
  ConsumerState<PasswordRecoveryIssueDialog> createState() =>
      _PasswordRecoveryIssueDialogState();
}

class _PasswordRecoveryIssueDialogState
    extends ConsumerState<PasswordRecoveryIssueDialog> {
  final _identifier = TextEditingController();
  String? _code;
  String? _error;
  bool _issuing = false;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _issue() async {
    if (_issuing || _identifier.text.trim().isEmpty) return;
    setState(() {
      _issuing = true;
      _error = null;
    });
    try {
      final code = await ref
          .read(authRemoteDataSourceProvider)
          .issueRecoveryCode(_identifier.text.trim());
      if (mounted) setState(() => _code = code);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _issuing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(appTr('Cấp mã khôi phục mật khẩu')),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_code == null)
                TextField(
                  controller: _identifier,
                  enabled: !_issuing,
                  decoration: InputDecoration(
                    labelText: appTr('Số điện thoại hoặc email'),
                  ),
                  onChanged: (_) => setState(() {}),
                )
              else ...[
                Text(
                  appTr(
                    'Xác minh người yêu cầu trước khi chuyển mã qua kênh riêng. Mã dùng một lần trong 15 phút.',
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(_code!),
              ],
              if (_error != null) Text(_error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _issuing ? null : () => Navigator.of(context).pop(),
          child: Text(appTr('Đóng')),
        ),
        if (_code == null)
          FilledButton(
            onPressed: _issuing || _identifier.text.trim().isEmpty
                ? null
                : _issue,
            child: Text(_issuing ? appTr('Đang cấp…') : appTr('Cấp mã')),
          )
        else
          FilledButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: _code!)),
            child: Text(appTr('Sao chép mã')),
          ),
      ],
    );
  }
}
