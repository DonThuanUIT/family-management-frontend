import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/text_editing_dialog.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_page_header.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../../core/widgets/heritage_status_badge.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/datasources/contribution_remote_data_source.dart';
import '../../data/models/contribution_models.dart';
import '../providers/contribution_ui_provider.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Đối soát Chuyển khoản cho Thủ quỹ (US-50, Task #178).
/// Cho phép tải ảnh chụp màn hình chuyển khoản/sao kê, nhập mã giao dịch ngân hàng và bấm xác nhận khớp số liệu.
/// Nối 100% Backend REST API (GET /api/v1/contributions/cash/unreconciled, PUT /api/v1/contributions/cash/{id}/reconcile).
class BankReconciliationScreen extends ConsumerStatefulWidget {
  final String? eventId;

  const BankReconciliationScreen({super.key, this.eventId});

  @override
  ConsumerState<BankReconciliationScreen> createState() =>
      _BankReconciliationScreenState();
}

class _BankReconciliationScreenState
    extends ConsumerState<BankReconciliationScreen> {
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  String? _selectedEventId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(eventListProvider.notifier).loadEvents();
      ref.invalidate(unreconciledContributionsProvider);
    });
  }

  Future<void> _showReconcileDialog(UnreconciledContributionDto item) async {
    final defaultCode =
        (item.bankTransactionCode != null &&
            item.bankTransactionCode!.trim().isNotEmpty)
        ? item.bankTransactionCode!.trim()
        : item.receiptNumber.trim();
    final codeCtrl = TextEditingController(text: defaultCode);
    final proofCtrl = TextEditingController(text: item.transferProofUrl ?? '');
    final noteCtrl = TextEditingController();
    bool isSubmitting = false;
    bool isUploadingProof = false;
    Uint8List? pickedImageBytes;
    String? pickedFileName;

    await showTextEditingDialog<void>(
      context: context,
      controllers: [codeCtrl, proofCtrl, noteCtrl],
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.verified,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Đối Soát Khoản Chuyển Khoản'),
                        style: TextStyle(
                          fontFamily: AppTypography.serif,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        appTr(
                          'Thủ quỹ đối soát với sao kê ngân hàng & đính kèm ảnh',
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
            content: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thông tin giao dịch
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.receiptNumber,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.mono(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _currencyFormat.format(item.amount),
                                style: AppTypography.mono(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            appTr(
                              'Người chuyển: ${item.payerMemberName ?? item.payerMemberId}',
                            ),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: AppColors.ink,
                            ),
                          ),
                          if (item.eventName != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              appTr('Sự kiện: ${item.eventName}'),
                              style: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      appTr('Mã giao dịch ngân hàng (FT / Ref Code) *'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: codeCtrl,
                      decoration: InputDecoration(
                        hintText: appTr('VD: FT240987654321 hoặc 992834'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      appTr('Ảnh sao kê / ảnh chụp màn hình biên lai'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: (isSubmitting || isUploadingProof)
                            ? null
                            : () async {
                                final picked = await FilePicker.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: [
                                    'jpg',
                                    'jpeg',
                                    'png',
                                    'pdf',
                                  ],
                                );
                                if (picked.isEmpty) {
                                  return;
                                }
                                final file = picked.first;
                                final bytes = await file.readAsBytes();
                                setDialogState(() {
                                  isUploadingProof = true;
                                });
                                try {
                                  final uploaded = await ref
                                      .read(
                                        contributionRemoteDataSourceProvider,
                                      )
                                      .uploadTransferProof(
                                        item.contributionId,
                                        bytes,
                                        file.name,
                                      );
                                  if (!ctx.mounted) return;
                                  final lower = file.name.toLowerCase();
                                  setDialogState(() {
                                    proofCtrl.text = uploaded['proofUrl'] ?? '';
                                    pickedFileName =
                                        uploaded['fileName'] ?? file.name;
                                    pickedImageBytes = lower.endsWith('.pdf')
                                        ? null
                                        : bytes;
                                  });
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  await showErrorMessageBox(
                                    context: ctx,
                                    title: appTr('Không thể tải ảnh sao kê'),
                                    error: e,
                                  );
                                } finally {
                                  if (ctx.mounted) {
                                    setDialogState(() {
                                      isUploadingProof = false;
                                    });
                                  }
                                }
                              },
                        icon: isUploadingProof
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.upload_file_rounded, size: 18),
                        label: Text(
                          isUploadingProof
                              ? appTr('Đang tải ảnh sao kê...')
                              : appTr(
                                  'Chọn ảnh chụp màn hình (PNG, JPG) hoặc PDF',
                                ),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    if (pickedFileName != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (pickedImageBytes != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.memory(
                                  pickedImageBytes!,
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              const Icon(
                                Icons.picture_as_pdf_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                appTr('Đã đính kèm: $pickedFileName'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                setDialogState(() {
                                  pickedImageBytes = null;
                                  pickedFileName = null;
                                  proofCtrl.clear();
                                });
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.inkMuted,
                              ),
                              visualDensity: VisualDensity.compact,
                              tooltip: appTr('Gỡ tệp'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    TextField(
                      controller: proofCtrl,
                      decoration: InputDecoration(
                        hintText: appTr(
                          'Hoặc dán đường dẫn ảnh sao kê (https://...)',
                        ),
                        prefixIcon: const Icon(Icons.image, size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      appTr('Ghi chú đối soát (tùy chọn)'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: appTr(
                          'Đã kiểm tra khớp lệnh tài khoản Vietcombank...',
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        contentPadding: const EdgeInsets.all(10),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                child: Text(appTr('Hủy')),
              ),
              ElevatedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final code = codeCtrl.text.trim();
                        if (code.isEmpty) {
                          showWarningMessageBox(
                            context: ctx,
                            title: appTr('Thiếu Thông Tin Đối Soát'),
                            message: appTr(
                              'Vui lòng nhập mã giao dịch ngân hàng (FT / Ref Code) từ sao kê!',
                            ),
                          );
                          return;
                        }

                        setDialogState(() {
                          isSubmitting = true;
                        });

                        try {
                          await ref
                              .read(contributionUiProvider.notifier)
                              .reconcileContribution(
                                contributionId: item.contributionId,
                                bankTransactionCode: code,
                                transferProofUrl: proofCtrl.text.trim(),
                                note: noteCtrl.text.trim(),
                              );

                          ref.invalidate(
                            unreconciledContributionsProvider(item.eventId),
                          );
                          ref.invalidate(contributionUiProvider);
                          ref.invalidate(myContributionHistoryProvider);

                          if (mounted && ctx.mounted) {
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  appTr(
                                    'Đã xác nhận khớp số liệu thành công cho mã ${item.receiptNumber}!',
                                  ),
                                ),
                                backgroundColor: AppColors.emerald,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                          });
                          if (ctx.mounted) {
                            showErrorMessageBox(
                              context: ctx,
                              title: appTr('Lỗi Đối Soát Ngân Hàng'),
                              error: e,
                            );
                          }
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check, size: 16),
                label: Text(appTr('Xác Nhận Khớp Số Liệu')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventState = ref.watch(eventListProvider);
    final events = eventState.events
        .where(
          (event) =>
              ref.watch(canManageContributionEventProvider(event.eventId)),
        )
        .toList();
    final requestedId = _selectedEventId ?? widget.eventId;
    final eventId = events.any((event) => event.eventId == requestedId)
        ? requestedId
        : events.firstOrNull?.eventId;

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/contributions'),
      ),
      body: eventId == null
          ? Center(
              child: eventState.isLoading
                  ? const CircularProgressIndicator(color: AppColors.primary)
                  : eventState.errorMessage != null
                  ? ListTile(
                      title: Text(eventState.errorMessage!),
                      trailing: TextButton(
                        onPressed: () =>
                            ref.read(eventListProvider.notifier).loadEvents(),
                        child: Text(appTr('Thử lại')),
                      ),
                    )
                  : Text(
                      appTr(
                        'Bạn chưa có quyền đối soát VietQR cho sự kiện nào.',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        color: AppColors.inkSecondary,
                      ),
                    ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: HeritageCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: DropdownButtonFormField<String>(
                          menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                          borderRadius: AppTheme.dropdownBorderRadius,
                          dropdownColor: AppColors.surface,
                          style: AppTheme.dropdownTextStyle,
                          icon: AppTheme.dropdownIcon,
                          key: ValueKey(eventId),
                          initialValue: eventId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: appTr('Sự kiện đối soát VietQR'),
                            prefixIcon: Icon(
                              Icons.festival_outlined,
                              color: AppColors.primary,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          items: [
                            for (final event in events)
                              DropdownMenuItem(
                                value: event.eventId,
                                child: Text(
                                  event.eventName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _selectedEventId = value),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: _buildPending(context, eventId)),
              ],
            ),
    );
  }

  Widget _buildPending(BuildContext context, String eventId) {
    final unreconciledAsync = ref.watch(
      unreconciledContributionsProvider(eventId),
    );
    return unreconciledAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: AppColors.danger,
              ),
              const SizedBox(height: 12),
              Text(
                formatErrorMessage(err),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.danger),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () =>
                    ref.refresh(unreconciledContributionsProvider(eventId)),
                child: Text(appTr('Thử lại')),
              ),
            ],
          ),
        ),
      ),
      data: (unreconciledList) {
        final totalPendingAmount = unreconciledList.fold<double>(
          0,
          (sum, item) => sum + item.amount,
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 720;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? AppSpacing.lg : AppSpacing.md,
                16,
                isDesktop ? AppSpacing.lg : AppSpacing.md,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HeritagePageHeader(
                        title: appTr('Đối Soát VietQR'),
                        subtitle: appTr(
                          'Đối chiếu mã lượt, số tiền và mã giao dịch trên sao kê ngân hàng',
                        ),
                        badges: [
                          HeritageStatusBadge(
                            label: appTr('Đối soát 1:1 sao kê'),
                            tone: HeritageBadgeTone.gold,
                            icon: Icons.verified_outlined,
                          ),
                        ],
                        actions: [
                          OutlinedButton.icon(
                            onPressed: () => ref.refresh(
                              unreconciledContributionsProvider(eventId),
                            ),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: Text(appTr('Làm mới')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Dải 2 thẻ HeritageKpiCard
                      if (constraints.maxWidth >= 640)
                        Row(
                          children: [
                            Expanded(
                              child: HeritageKpiCard(
                                label: appTr('Giao dịch chờ đối soát'),
                                value: appTr(
                                  '${unreconciledList.length} khoản',
                                ),
                                subtitle: appTr(
                                  'Cần thủ quỹ xác nhận khớp lệnh',
                                ),
                                icon: Icons.pending_actions,
                                accentColor: AppColors.amber,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: HeritageKpiCard(
                                label: appTr('Tổng giá trị chờ khớp'),
                                value: _currencyFormat.format(
                                  totalPendingAmount,
                                ),
                                subtitle: appTr(
                                  'Chuyển khoản VietQR / Ngân hàng',
                                ),
                                icon: Icons.account_balance_wallet_outlined,
                                accentColor: AppColors.primary,
                                useMonoValue: true,
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          children: [
                            HeritageKpiCard(
                              label: appTr('Giao dịch chờ đối soát'),
                              value: appTr('${unreconciledList.length} khoản'),
                              subtitle: appTr('Cần thủ quỹ xác nhận khớp lệnh'),
                              icon: Icons.pending_actions,
                              accentColor: AppColors.amber,
                            ),
                            const SizedBox(height: 12),
                            HeritageKpiCard(
                              label: appTr('Tổng giá trị chờ khớp'),
                              value: _currencyFormat.format(totalPendingAmount),
                              subtitle: appTr(
                                'Chuyển khoản VietQR / Ngân hàng',
                              ),
                              icon: Icons.account_balance_wallet_outlined,
                              accentColor: AppColors.primary,
                              useMonoValue: true,
                            ),
                          ],
                        ),
                      const SizedBox(height: 20),

                      if (unreconciledList.isEmpty)
                        HeritageCard(
                          padding: const EdgeInsets.all(36),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.emerald,
                                  size: 48,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  appTr(
                                    'Tất cả các khoản chuyển khoản ngân hàng đã được đối soát khớp số 100%!',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: unreconciledList.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (ctx, idx) {
                            final item = unreconciledList[idx];
                            final dateStr = item.contributionDate != null
                                ? _dateFormat.format(item.contributionDate!)
                                : appTr('Chưa cập nhật');

                            return HeritageCard(
                              padding: const EdgeInsets.all(16),
                              child: LayoutBuilder(
                                builder: (context, cardBox) {
                                  final wideCard = cardBox.maxWidth >= 680;
                                  final iconBox = Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.qr_code_2,
                                      color: AppColors.primary,
                                      size: 24,
                                    ),
                                  );

                                  final actionButton = ElevatedButton.icon(
                                    onPressed: () => _showReconcileDialog(item),
                                    icon: const Icon(Icons.rule, size: 16),
                                    label: Text(appTr('Đối Soát Khớp Số')),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                    ),
                                  );

                                  if (wideCard) {
                                    return Row(
                                      children: [
                                        iconBox,
                                        const SizedBox(width: 14),
                                        Expanded(
                                          flex: 4,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.receiptNumber,
                                                style: AppTypography.mono(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12.5,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.payerMemberName ??
                                                    item.payerMemberId,
                                                style: const TextStyle(
                                                  fontFamily:
                                                      AppTypography.sans,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                              Text(
                                                appTr(
                                                  'Ngày: $dateStr • Sự kiện: ${item.eventName ?? item.eventId}',
                                                ),
                                                style: const TextStyle(
                                                  fontFamily:
                                                      AppTypography.sans,
                                                  fontSize: 12,
                                                  color: AppColors.inkSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              _currencyFormat.format(
                                                item.amount,
                                              ),
                                              style: AppTypography.mono(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: AppColors.emerald,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            HeritageStatusBadge(
                                              label: appTr(
                                                'Chờ đối soát sao kê',
                                              ),
                                              tone: HeritageBadgeTone.amber,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 14),
                                        actionButton,
                                      ],
                                    );
                                  }

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          iconBox,
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              item.receiptNumber,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.mono(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12.5,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _currencyFormat.format(item.amount),
                                            style: AppTypography.mono(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                              color: AppColors.emerald,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        item.payerMemberName ??
                                            item.payerMemberId,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        appTr(
                                          'Ngày: $dateStr • Sự kiện: ${item.eventName ?? item.eventId}',
                                        ),
                                        style: const TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 12,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: HeritageStatusBadge(
                                          label: appTr('Chờ đối soát sao kê'),
                                          tone: HeritageBadgeTone.amber,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      actionButton,
                                    ],
                                  );
                                },
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
