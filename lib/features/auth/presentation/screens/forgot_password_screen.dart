import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/heritage_bronze_drum_background.dart';
import '../../data/datasources/auth_remote_datasource.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(authRemoteDataSourceProvider)
          .resetPassword(_code.text.trim(), _password.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã đặt lại mật khẩu. Bạn có thể đăng nhập.'),
        ),
      );
      context.go('/login');
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Khôi phục mật khẩu')),
      body: HeritageBronzeDrumBackground(
        opacity: 0.19,
        desktopMaxSize: 1040.0,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Xin mã khôi phục dùng một lần từ quản trị viên hoặc Trưởng tộc. Mã có hiệu lực 15 phút.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _code,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(
                        labelText: 'Mã khôi phục',
                      ),
                      validator: (value) =>
                          RegExp(r'^[A-Za-z0-9_-]{43}$')
                              .hasMatch(value?.trim() ?? '')
                          ? null
                          : 'Nhập mã khôi phục hợp lệ',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Mật khẩu mới',
                      ),
                      validator: (value) => (value?.trim().length ?? 0) < 8
                          ? 'Mật khẩu mới cần ít nhất 8 ký tự'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Nhập lại mật khẩu',
                      ),
                      validator: (value) =>
                          value?.trim() == _password.text.trim()
                          ? null
                          : 'Mật khẩu nhập lại chưa khớp',
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _saving ? null : _reset,
                      child: Text(
                        _saving ? 'Đang đặt lại…' : 'Đặt lại mật khẩu',
                      ),
                    ),
                    TextButton(
                      onPressed: _saving ? null : () => context.go('/login'),
                      child: const Text('Quay lại đăng nhập'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
