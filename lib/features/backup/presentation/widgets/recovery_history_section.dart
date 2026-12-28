import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/backup_admin_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khối nhật ký các lần diễn tập phục hồi an toàn gần đây (US-74).
class RecoveryHistorySection extends StatelessWidget {
  final List<RecoveryRunModel> recoveries;

  const RecoveryHistorySection({super.key, required this.recoveries});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.1),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.health_and_safety_outlined,
                  size: 18,
                  color: AppColors.tealLedger,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appTr('Lịch Sử Chạy Thử Khôi Phục An Toàn'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      appTr(
                        'Giải mã và nạp thử vào vùng dữ liệu tạm để kiểm tra tính toàn vẹn Sổ quỹ trước khi dùng thật',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (recoveries.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                appTr('Chưa có lần chạy thử khôi phục nào được thực hiện.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12.5,
                  color: AppColors.inkSecondary,
                ),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < recoveries.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _RecoveryRowCard(run: recoveries[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _RecoveryRowCard extends StatelessWidget {
  final RecoveryRunModel run;

  const _RecoveryRowCard({required this.run});

  @override
  Widget build(BuildContext context) {
    final isPassed = run.isPassed;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPassed ? AppColors.emeraldSoft : AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPassed
              ? AppColors.emerald.withAlpha(80)
              : AppColors.danger.withAlpha(80),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      run.recoveryId,
                      style: AppTypography.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '← ${run.backupId}',
                      style: AppTypography.mono(
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isPassed
                          ? AppColors.emerald.withAlpha(80)
                          : AppColors.danger.withAlpha(80),
                    ),
                  ),
                  child: Text(
                    run.statusLabel,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: isPassed ? AppColors.emerald : AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _CheckChip(appTr('Toàn vẹn dữ liệu'), run.integrityOk == true),
              _CheckChip(appTr('Giải mã an toàn'), run.decryptionOk == true),
              _CheckChip(appTr('Chuỗi Sổ cái'), run.chainValid == true),
              Text(
                appTr(
                      '${run.tableCount ?? 0} bảng • ${run.rowCount ?? 0} dòng • ',
                    ) +
                    appTr(
                      '${run.ledgerEntryCount ?? 0} Sổ cái • ${run.formattedDuration} • ',
                    ) +
                    '${run.formattedStartedAt}',
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
          if (run.mismatches.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final mismatch in run.mismatches)
              Text(
                '• $mismatch',
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11,
                  color: AppColors.danger,
                ),
              ),
          ],
          if (run.errorMessage != null && run.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              run.errorMessage!,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11,
                color: AppColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CheckChip extends StatelessWidget {
  final String label;
  final bool ok;

  const _CheckChip(this.label, this.ok);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: ok ? AppColors.emeraldSoft : AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_rounded : Icons.close_rounded,
            size: 12,
            color: ok ? AppColors.emerald : AppColors.danger,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: ok ? AppColors.emerald : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
