import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/vietnamese_money_converter.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/contribution_models.dart';
import '../services/contribution_pdf_service.dart';

import '../../../../core/l10n/app_translator.dart';

/// Task #74: Hộp thoại In / Xuất Phiếu Thu Điện Tử & Chứng Nhận Công Đức Dòng Họ.
/// Chuẩn hóa theo tiêu chuẩn UI/UX Pro Max:
/// - Vùng chạm >= 44x44pt, độ tương phản >= 4.5:1.
/// - Sao chép mã biên lai 1-chạm (Clipboard).
/// - Con dấu mộc đỏ nghiêng tự nhiên tạo cảm giác chân thực giấy dó truyền thống.
class ElectronicReceiptDialog extends ConsumerWidget {
  final ElectronicReceiptDto? cashReceipt;
  final InKindElectronicReceiptDto? inKindReceipt;
  final String? clanName;

  const ElectronicReceiptDialog({
    super.key,
    this.cashReceipt,
    this.inKindReceipt,
    this.clanName,
  }) : assert(
         cashReceipt != null || inKindReceipt != null,
         'Phải truyền cashReceipt hoặc inKindReceipt',
       );

  bool get isInKind => inKindReceipt != null;

  String get receiptNumber =>
      isInKind ? inKindReceipt!.receiptNumber : cashReceipt!.receiptNumber;

  String get payerName => isInKind
      ? (inKindReceipt!.payerMemberName ?? inKindReceipt!.payerMemberId)
      : (cashReceipt!.payerMemberName ?? cashReceipt!.payerMemberId);

  String get eventName => isInKind
      ? (inKindReceipt!.eventName ??
            appTr('Đại Lễ Giỗ Tổ Thủy Tộc Xuân Bính Ngọ 2026'))
      : (cashReceipt!.eventName ??
            appTr('Đại Lễ Giỗ Tổ Thủy Tộc Xuân Bính Ngọ 2026'));

  DateTime get date => isInKind
      ? (inKindReceipt!.contributionDate ?? DateTime.now())
      : (cashReceipt!.contributionDate ?? DateTime.now());

  List<MemberAllocationDto> get allocations =>
      isInKind ? inKindReceipt!.allocations : cashReceipt!.allocations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedClanName =
        (clanName?.trim().isNotEmpty == true
                ? clanName!.trim()
                : ref.watch(authStateProvider.select((s) => s.user?.clanName)))
            ?.trim();
    final clanTitle = (resolvedClanName != null && resolvedClanName.isNotEmpty)
        ? appTr('HỘI ĐỒNG GIA TỘC ${resolvedClanName.toUpperCase()}')
        : appTr('HỘI ĐỒNG GIA TỘC');
    final currencyFormatter = NumberFormat.currency(
      locale: 'vi_VN',
      symbol: 'đ',
    );
    final formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(date);

    final amountValue = isInKind
        ? inKindReceipt!.convertedMonetaryValue
        : cashReceipt!.amount;
    final rawAmountWords = isInKind
        ? (inKindReceipt!.convertedMonetaryValueInWords ?? '')
        : (cashReceipt!.amountInWords ?? '');
    final amountWords =
        (rawAmountWords.isNotEmpty && !rawAmountWords.contains(RegExp(r'\d')))
        ? rawAmountWords
        : VietnameseMoneyConverter.toWords(amountValue);
    final isAddedToClanAssets =
        isInKind &&
        inKindReceipt!.processingStatus ==
            InKindProcessingStatus.AddedToCommonAssets;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660, maxHeight: 880),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.gold, width: 2.5),
            boxShadow: AppShadows.elevatedShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(13),
                    topRight: Radius.circular(13),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified,
                      color: AppColors.goldBright,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        appTr('PHIẾU THU & CHỨNG NHẬN CÔNG ĐỨC ĐIỆN TỬ'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: appTr('Đóng'),
                    ),
                  ],
                ),
              ),

              // Scrollable Receipt Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Tiêu đề & Dòng tộc
                      Text(
                        clanTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                          color: AppColors.primary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appTr('BAN QUẢN LÝ TÀI CHÍNH & TỪ ĐƯỜNG TỔ'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '✦ ✦ ✦',
                        style: TextStyle(color: AppColors.gold, fontSize: 11),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        isInKind
                            ? appTr('BIÊN LAI TIẾP NHẬN HIỆN VẬT ĐÓNG GÓP')
                            : appTr('PHIẾU THU CÔNG ĐỨC DÒNG HỌ'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTypography.serif,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Mã số biên lai kèm nút sao chép 1-chạm
                      Tooltip(
                        message: appTr('Bấm để sao chép mã biên lai'),
                        child: InkWell(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: receiptNumber),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  appTr(
                                    'Đã sao chép mã biên lai "$receiptNumber" vào bộ nhớ tạm!',
                                  ),
                                ),
                                backgroundColor: AppColors.emerald,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    appTr('Mã số biên lai: $receiptNumber'),
                                    style: AppTypography.mono(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.copy_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const Divider(height: 28, color: AppColors.border),

                      // Thông tin cơ bản
                      _buildRow(
                        appTr('Sự kiện / Lễ giỗ:'),
                        eventName,
                        isBold: true,
                      ),
                      const SizedBox(height: 8),
                      _buildRow(appTr('Thời gian ghi nhận:'), formattedDate),
                      const SizedBox(height: 8),
                      _buildRow(
                        appTr('Người đóng góp:'),
                        payerName,
                        isBold: true,
                        highlightColor: AppColors.primary,
                      ),
                      const SizedBox(height: 8),

                      if (isInKind) ...[
                        _buildRow(
                          appTr('Hiện vật dâng lễ:'),
                          inKindReceipt!.itemName,
                          isBold: true,
                        ),
                        const SizedBox(height: 8),
                        _buildRow(
                          appTr('Số lượng / Đơn vị:'),
                          '${inKindReceipt!.quantity} ${inKindReceipt!.unit}',
                        ),
                        const SizedBox(height: 8),
                        _buildRow(
                          appTr('Cách thức định giá:'),
                          inKindReceipt!.conversionMethod.displayName,
                        ),
                        const SizedBox(height: 8),
                        _buildRow(
                          appTr('Giá trị quy đổi:'),
                          currencyFormatter.format(amountValue),
                          isBold: true,
                          isMono: true,
                          highlightColor: AppColors.emerald,
                        ),
                        const SizedBox(height: 8),
                        _buildRow(
                          appTr('Trạng thái vòng đời:'),
                          inKindReceipt!.processingStatus.displayName,
                          highlightColor: Color(
                            inKindReceipt!.processingStatus.colorValue,
                          ),
                        ),
                        if (inKindReceipt!.storageLocation != null) ...[
                          const SizedBox(height: 8),
                          _buildRow(
                            appTr('Vị trí lưu kho:'),
                            inKindReceipt!.storageLocation!,
                            isBold: true,
                          ),
                        ],
                      ] else ...[
                        _buildRow(
                          appTr('Hình thức đóng góp:'),
                          cashReceipt!.paymentMethod.displayName,
                        ),
                        const SizedBox(height: 8),
                        _buildRow(
                          appTr('Số tiền cúng đức:'),
                          currencyFormatter.format(amountValue),
                          isBold: true,
                          isMono: true,
                          highlightColor: AppColors.emerald,
                        ),
                      ],

                      if (amountWords.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appTr('Bằng chữ: '),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  amountWords,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 13.5,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Danh sách phân bổ cho nhiều con cháu
                      if (allocations.length > 1) ...[
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            appTr(
                              'Danh sách con cháu đồng ghi nhận công đức (${allocations.length} người):',
                            ),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: allocations.map((alloc) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '• ${alloc.memberName} (${alloc.generation})',
                                        style: const TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      currencyFormatter.format(alloc.amount),
                                      style: AppTypography.mono(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${alloc.percentage.toStringAsFixed(0)}%)',
                                      style: AppTypography.mono(
                                        fontSize: 11.5,
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],

                      if (isAddedToClanAssets) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldSoft,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: AppColors.gold),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.account_balance,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appTr(
                                    'Hiện vật đã được Hội đồng gia tộc kiểm tra & nhập Tài sản chung Từ Đường (Đã ghi danh Sổ đóng góp Gia Tộc).',
                                  ),
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Con dấu & Chữ ký 2 bên thực tế (co giãn an toàn trên Mobile)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildSigner(
                              appTr('NGƯỜI DÂNG LỄ'),
                              appTr('(Ký & ghi rõ họ tên)'),
                              payerName,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Transform.rotate(
                              angle: -0.05,
                              child: _buildTreasurerStamp(
                                appTr('NGƯỜI THU TIỀN / THỦ QUỸ'),
                                appTr('(Ký nhận & Đóng mộc chứng thực)'),
                                appTr('Ban Tiếp Nhận & Thủ Quỹ Gia Tộc'),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              size: 18,
                              color: AppColors.emerald,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                appTr(
                                  'Chứng từ điện tử hợp lệ được cấp bởi Ban Tài Chính Sự Kiện ${date.year}. Đã ghi nhận vào Sổ cái gia tộc & đối soát 1:1',
                                ),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Action Buttons (Touch target >= 44dp, tự xuống dòng trên Mobile)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  border: Border(top: BorderSide(color: AppColors.border)),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(13),
                    bottomRight: Radius.circular(13),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runAlignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back, size: 16),
                        label: Text(appTr('Quay lại')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.inkSecondary,
                          side: const BorderSide(color: AppColors.gold),
                          minimumSize: const Size(88, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              try {
                                await ContributionPdfService.downloadReceiptPdf(
                                  cashReceipt: cashReceipt,
                                  inKindReceipt: inKindReceipt,
                                  clanName: resolvedClanName,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        appTr(
                                          'Đã tải xuống phiếu thu Phieu_Thu_$receiptNumber.pdf',
                                        ),
                                      ),
                                      backgroundColor: AppColors.emerald,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        appTr('Lỗi tải tệp PDF: $e'),
                                      ),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.download, size: 16),
                            label: Text(appTr('Tải PDF')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.emerald,
                              side: const BorderSide(color: AppColors.emerald),
                              minimumSize: const Size(100, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () async {
                              try {
                                await ContributionPdfService.exportReceiptPdf(
                                  cashReceipt: cashReceipt,
                                  inKindReceipt: inKindReceipt,
                                  clanName: resolvedClanName,
                                );
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        appTr('Lỗi in phiếu thu: $e'),
                                      ),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.print, size: 16),
                            label: Text(appTr('In Phiếu Thu')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(120, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(
    String label,
    String value, {
    bool isBold = false,
    bool isMono = false,
    Color? highlightColor,
  }) {
    final valueColor = highlightColor ?? AppColors.ink;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: 4,
          fit: FlexFit.tight,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: Text(
            value,
            style: isMono
                ? AppTypography.mono(
                    fontSize: 13.5,
                    fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                    color: valueColor,
                  )
                : TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13.5,
                    fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                    color: valueColor,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSigner(String title, String subtitle, String name) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 10.5,
            fontStyle: FontStyle.italic,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 38),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }

  Widget _buildTreasurerStamp(String title, String subtitle, String name) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 10.5,
                fontStyle: FontStyle.italic,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 38),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
        Positioned(
          top: 14,
          child: Opacity(
            opacity: 0.90,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.danger, width: 2.2),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      appTr('BAN TÀI CHÍNH'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        color: AppColors.danger,
                        fontWeight: FontWeight.bold,
                        fontSize: 7.2,
                      ),
                    ),
                    Text(
                      appTr('★ CHỨNG THỰC ★'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        color: AppColors.danger,
                        fontWeight: FontWeight.w900,
                        fontSize: 6.2,
                      ),
                    ),
                    Text(
                      appTr('CÔNG ĐỨC'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        color: AppColors.danger,
                        fontWeight: FontWeight.bold,
                        fontSize: 7.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
