import '../../../auth/presentation/providers/profile_provider.dart';
import '../../../../core/utils/formatters.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../providers/member_privacy_provider.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Cài đặt Quyền riêng tư Cá nhân của Thành viên (US-25).
/// Cho phép thành viên tự quyết định chia sẻ ngày sinh, số điện thoại và email.
class PrivacySettingsScreen extends ConsumerWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(memberPrivacyProvider);
    final notifier = ref.read(memberPrivacyProvider.notifier);
    final profileState = ref.watch(profileProvider);
    final authUser = ref.watch(authStateProvider).user;

    // Lắng nghe thay đổi để hiển thị thông báo
    ref.listen<MemberPrivacyState>(memberPrivacyProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(next.errorMessage!)),
              ],
            ),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (next.successMessage != null &&
          next.successMessage != prev?.successMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(next.successMessage!)),
              ],
            ),
            backgroundColor: AppColors.emerald,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        HeritageNavBar(
          currentRoute: '/privacy-settings',
          customTitle: appTr('Quyền riêng tư'),
        ),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/privacy-settings',
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryCrimson),
            )
          : state.savedSettings == null && state.errorMessage != null
          ? Center(
              child: TextButton.icon(
                onPressed: notifier.loadSettings,
                icon: const Icon(Icons.refresh),
                label: Text(appTr('Không tải được quyền riêng tư. Thử lại')),
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryCrimson,
              onRefresh: () => notifier.loadSettings(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildInfoBanner(context),
                        const SizedBox(height: 20),
                        _buildSettingsCard(context, state, notifier),
                        const SizedBox(height: 20),
                        if (profileState.isLoading)
                          const LinearProgressIndicator()
                        else if (profileState.profile == null)
                          TextButton.icon(
                            onPressed: ref
                                .read(profileProvider.notifier)
                                .loadProfile,
                            icon: const Icon(Icons.refresh),
                            label: Text(appTr('Không tải được hồ sơ. Thử lại')),
                          )
                        else
                          _buildLivePreviewCard(
                            context,
                            state,
                            authUser?.fullName,
                            profileState,
                          ),
                        const SizedBox(height: 24),
                        _buildActionButtons(context, state, notifier),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildInfoBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: AppTheme.secondaryGold, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appTr('Ai có thể xem thông tin của bạn?'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  appTr(
                    'Ngày sinh, số điện thoại và email được giữ riêng theo mặc định. Khi bật chia sẻ, các thành viên trong dòng họ có thể xem mục đó. Trưởng tộc, Trưởng chi và người được cấp quyền vẫn có thể xem theo phạm vi phụ trách.',
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(
    BuildContext context,
    MemberPrivacyState state,
    MemberPrivacyNotifier notifier,
  ) {
    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Text(
                appTr('Tùy chọn chia sẻ thông tin'),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.surfaceSubtle),
            _buildSwitchItem(
              title: appTr('Chia sẻ ngày sinh'),
              subtitle: appTr(
                'Thành viên trong dòng họ có thể xem ngày sinh của bạn.',
              ),
              icon: Icons.cake_outlined,
              value: state.draftShareDateOfBirth,
              onChanged: notifier.toggleShareDateOfBirth,
            ),
            const Divider(
              height: 1,
              color: AppColors.surfaceSubtle,
              indent: 56,
            ),
            _buildSwitchItem(
              title: appTr('Chia sẻ số điện thoại'),
              subtitle: appTr(
                'Thành viên trong dòng họ có thể xem số điện thoại của bạn.',
              ),
              icon: Icons.phone_outlined,
              value: state.draftSharePhoneNumber,
              onChanged: notifier.toggleSharePhoneNumber,
            ),
            const Divider(
              height: 1,
              color: AppColors.surfaceSubtle,
              indent: 56,
            ),
            _buildSwitchItem(
              title: appTr('Chia sẻ email'),
              subtitle: appTr(
                'Thành viên trong dòng họ có thể xem địa chỉ email của bạn.',
              ),
              icon: Icons.email_outlined,
              value: state.draftShareEmail,
              onChanged: notifier.toggleShareEmail,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeTrackColor: AppTheme.primaryCrimson,
      activeThumbColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: value
              ? AppTheme.primaryCrimson.withAlpha(20)
              : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 20,
          color: value ? AppTheme.primaryCrimson : AppColors.inkMuted,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
      ),
    );
  }

  Widget _buildLivePreviewCard(
    BuildContext context,
    MemberPrivacyState state,
    String? userName,
    ProfileState profileState,
  ) {
    final profile = profileState.profile!;
    String display(String? value) => value == null || value.trim().isEmpty
        ? appTr('Chưa cập nhật')
        : value.trim();
    final name = userName?.isNotEmpty == true
        ? userName!
        : appTr('Thành viên gia tộc');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.visibility_outlined,
                size: 18,
                color: AppColors.inkSecondary,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr('Thành viên khác sẽ thấy gì?'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primarySoft,
                      child: Text(
                        name.trim().isNotEmpty
                            ? name
                                  .trim()
                                  .split(RegExp(r'\s+'))
                                  .last[0]
                                  .toUpperCase()
                            : 'T',
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildPreviewRow(
                  icon: Icons.cake_outlined,
                  label: appTr('Ngày sinh'),
                  isVisible: state.draftShareDateOfBirth,
                  visibleText: profile.dateOfBirth == null
                      ? appTr('Chưa cập nhật')
                      : AppFormatters.formatDate(profile.dateOfBirth!),
                  restrictedText: appTr('Ngày sinh riêng tư'),
                ),
                const SizedBox(height: 6),
                _buildPreviewRow(
                  icon: Icons.phone_outlined,
                  label: appTr('Số điện thoại'),
                  isVisible: state.draftSharePhoneNumber,
                  visibleText: display(profile.phoneNumber),
                  restrictedText: appTr('Số điện thoại riêng tư'),
                ),
                const SizedBox(height: 6),
                _buildPreviewRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  isVisible: state.draftShareEmail,
                  visibleText: display(profile.email),
                  restrictedText: appTr('Email riêng tư'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewRow({
    required IconData icon,
    required String label,
    required bool isVisible,
    required String visibleText,
    required String restrictedText,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 14, color: AppColors.inkMuted),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 11.5,
            color: AppColors.inkMuted,
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: isVisible
                ? Text(
                    visibleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_outline,
                          size: 11,
                          color: AppColors.amber,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            restrictedText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    MemberPrivacyState state,
    MemberPrivacyNotifier notifier,
  ) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 12,
        runSpacing: 10,
        children: [
          if (state.hasChanges)
            OutlinedButton(
              onPressed: state.isSaving ? null : notifier.resetChanges,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                side: const BorderSide(color: AppColors.borderStrong),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
              child: Text(
                appTr('Khôi phục'),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSecondary,
                ),
              ),
            ),
          ElevatedButton(
            onPressed: (state.hasChanges && !state.isSaving)
                ? notifier.saveSettings
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              disabledBackgroundColor: AppColors.border,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              elevation: 1,
            ),
            child: state.isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    appTr('Lưu thay đổi'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
