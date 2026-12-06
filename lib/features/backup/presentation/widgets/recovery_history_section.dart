import 'package:flutter/material.dart';

import '../../data/models/backup_admin_models.dart';

/// Khối nhật ký các lần diễn tập phục hồi an toàn gần đây (US-74).
class RecoveryHistorySection extends StatelessWidget {
  final List<RecoveryRunModel> recoveries;

  const RecoveryHistorySection({super.key, required this.recoveries});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6D7BC), width: 1.1),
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
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.health_and_safety_outlined,
                  size: 18,
                  color: Color(0xFF0F766E),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nhật Ký Diễn Tập Phục Hồi An Toàn',
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                    Text(
                      'Giải mã và nạp thử vào schema tạm để kiểm tra chuỗi hash Sổ cái trước khi vận hành thực tế',
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 11.5,
                        color: Color(0xFF6B584E),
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
                color: const Color(0xFFFAF8F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEDE6DE)),
              ),
              child: const Text(
                'Chưa có lần diễn tập phục hồi nào được thực hiện.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12.5,
                  color: Color(0xFF6B584E),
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
        color: isPassed ? const Color(0xFFF6FCF8) : const Color(0xFFFEF6F6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPassed ? const Color(0xFFBBF7D0) : const Color(0xFFFCA5A5),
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
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                    Text(
                      '← ${run.backupId}',
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 11.5,
                        color: Color(0xFF5C4A42),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isPassed
                          ? const Color(0xFF86EFAC)
                          : const Color(0xFFFCA5A5),
                    ),
                  ),
                  child: Text(
                    run.statusLabel,
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: isPassed
                          ? const Color(0xFF15803D)
                          : const Color(0xFFBA1A1A),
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
              _CheckChip('Toàn vẹn SHA-256', run.integrityOk == true),
              _CheckChip('Giải mã AES-256', run.decryptionOk == true),
              _CheckChip('Chuỗi Sổ cái', run.chainValid == true),
              Text(
                '${run.tableCount ?? 0} bảng • ${run.rowCount ?? 0} dòng • '
                '${run.ledgerEntryCount ?? 0} Sổ cái • ${run.formattedDuration} • '
                '${run.formattedStartedAt}',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11,
                  color: Color(0xFF5C4A42),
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
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11,
                  color: Color(0xFFBA1A1A),
                ),
              ),
          ],
          if (run.errorMessage != null && run.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              run.errorMessage!,
              style: const TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 11,
                color: Color(0xFFBA1A1A),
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
        color: ok ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_rounded : Icons.close_rounded,
            size: 12,
            color: ok ? const Color(0xFF15803D) : const Color(0xFFBA1A1A),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: ok ? const Color(0xFF15803D) : const Color(0xFFBA1A1A),
            ),
          ),
        ],
      ),
    );
  }
}
