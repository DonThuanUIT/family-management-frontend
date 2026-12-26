import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_bronze_drum_background.dart';

import '../../../../core/l10n/app_translator.dart';

/// Bảng giới thiệu bên trái trên màn hình Đăng nhập Desktop (phong cách Sơn Mài & Hoàng Kim).
class AuthEditorialPanel extends StatelessWidget {
  const AuthEditorialPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          bottomLeft: Radius.circular(20),
        ),
        border: Border(right: BorderSide(color: Color(0x4DE2B75B), width: 1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const BronzeDrumPanelOverlay(
            tintColor: AppColors.goldBright,
            opacity: 0.14,
            alignment: Alignment.center,
            size: 460,
            offset: Offset.zero,
          ),
          Padding(
            padding: const EdgeInsets.all(36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Brand Wordmark Header
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.primaryDeep,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: AppColors.goldBright,
                              width: 1.4,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.account_balance,
                              color: AppColors.goldBright,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'FamilyFund',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              Text(
                                appTr('GIA PHẢ & QUỸ DÒNG HỌ'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: Color(0xFFFDE8B9),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // 2. Pill Category
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(32),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.goldBright.withAlpha(110),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_tree,
                            size: 15,
                            color: AppColors.goldBright,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              appTr('CỔNG THÀNH VIÊN DÒNG HỌ'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFFDE8B9),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 3. Headline & Description
                    Text(
                      appTr('Gìn giữ cội nguồn, minh bạch tài chính gia tộc'),
                      style: TextStyle(
                        fontFamily: AppTypography.serif,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      appTr(
                        'Hệ thống phả hệ số tự động kết nối con cháu vào đúng nhánh gia đình, sổ cái tài chính phân cấp đối soát 1:1 bảo đảm sự hưng thịnh dài lâu.',
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFFF6DFC9),
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 4. Trust Pillars
                    _buildTrustPillar(
                      icon: Icons.verified,
                      text: appTr(
                        'Tự động khớp vào cây phả hệ qua mã liên kết thế hệ',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildTrustPillar(
                      icon: Icons.account_balance,
                      text: appTr(
                        'Sổ cái kiểm toán bất biến đối soát 1:1 sao kê ngân hàng',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildTrustPillar(
                      icon: Icons.celebration,
                      text: appTr(
                        'Tổ vai trò kiện và phân bổ ngân sách rõ ràng',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // 5. Patriarch Quote Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(56),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.goldBright.withAlpha(85),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.goldBright,
                            width: 1.3,
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            'K',
                            style: TextStyle(
                              color: Color(0xFFFFF8EE),
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appTr(
                                '“Cây có gốc mới nở cành xanh ngọn, nước có nguồn mới biển rộng sông sâu.”',
                              ),
                              style: TextStyle(
                                fontFamily: AppTypography.serif,
                                fontStyle: FontStyle.italic,
                                fontSize: 12.5,
                                color: Color(0xFFFFF8EE),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  appTr('Trưởng Tộc Lê Phúc Khang'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.goldBright,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  appTr('• Đời thứ 3'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFE7D8CC),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustPillar({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(24),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withAlpha(34), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: AppColors.goldBright,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: AppColors.ink),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
