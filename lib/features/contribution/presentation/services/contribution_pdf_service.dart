import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/contribution_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Dịch vụ xuất file PDF Sổ Cái và Biên Lai Điện Tử chuẩn Di Sản & In Ấn.
class ContributionPdfService {
  static const _assetLabelFormat = PdfPageFormat(
    50 * PdfPageFormat.mm,
    30 * PdfPageFormat.mm,
  );

  static Future<void> printAssetLabels(
    String assetName,
    List<String> codes,
  ) async {
    if (codes.isEmpty) {
      throw Exception(appTr('Không có mã tem QR nào để in.'));
    }
    pw.Font font;
    try {
      font = pw.Font.ttf(
        await rootBundle.load('assets/fonts/BeVietnamPro-Regular.ttf'),
      );
    } catch (_) {
      font = await PdfGoogleFonts.robotoRegular();
    }
    final document = pw.Document(theme: pw.ThemeData.withFont(base: font));
    for (final code in codes) {
      document.addPage(
        pw.Page(
          pageFormat: _assetLabelFormat,
          margin: const pw.EdgeInsets.all(4),
          build: (_) => pw.Row(
            children: [
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: code,
                width: 60,
                height: 60,
                padding: const pw.EdgeInsets.all(4),
              ),
              pw.SizedBox(width: 3),
              pw.Expanded(
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      assetName,
                      maxLines: 3,
                      overflow: pw.TextOverflow.clip,
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(code, style: const pw.TextStyle(fontSize: 6)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    final pdfBytes = await document.save();
    await Printing.layoutPdf(
      name: 'Tem_kho_bao_vat.pdf',
      format: _assetLabelFormat,
      onLayout: (_) async => pdfBytes,
    );
  }

  static Future<({pw.Font regular, pw.Font bold, pw.Font italic})>
  _loadVietnamesePdfFonts() async {
    try {
      final regularData = await rootBundle.load(
        'assets/fonts/BeVietnamPro-Regular.ttf',
      );
      final boldData = await rootBundle.load(
        'assets/fonts/BeVietnamPro-Bold.ttf',
      );
      final mediumData = await rootBundle.load(
        'assets/fonts/BeVietnamPro-Medium.ttf',
      );
      return (
        regular: pw.Font.ttf(regularData),
        bold: pw.Font.ttf(boldData),
        italic: pw.Font.ttf(mediumData),
      );
    } catch (_) {
      return (
        regular: await PdfGoogleFonts.robotoRegular(),
        bold: await PdfGoogleFonts.robotoBold(),
        italic: await PdfGoogleFonts.robotoItalic(),
      );
    }
  }

  static final currencyFormatter = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: 'đ',
  );

  /// Xuất file PDF Sổ Cái Đối Soát Đóng Góp Sự Kiện
  static Future<void> exportLedgerPdf({
    required String eventName,
    String? clanName,
    required List<ElectronicReceiptDto> cashReceipts,
    required List<InKindElectronicReceiptDto> inKindReceipts,
  }) async {
    final pdf = pw.Document();
    final pdfFonts = await _loadVietnamesePdfFonts();
    final font = pdfFonts.regular;
    final boldFont = pdfFonts.bold;
    final italicFont = pdfFonts.italic;

    final totalCash = cashReceipts.fold<double>(
      0.0,
      (sum, item) => sum + item.amount,
    );
    final totalInKind = inKindReceipts.fold<double>(
      0.0,
      (sum, item) => sum + item.convertedMonetaryValue,
    );
    final totalCount = cashReceipts.length + inKindReceipts.length;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
          italic: italicFont,
        ),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      clanName?.toUpperCase() ?? appTr('SỔ ĐÓNG GÓP'),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 10,
                        color: PdfColors.brown900,
                      ),
                    ),
                    pw.Text(
                      appTr('BAN QUẢN LÝ TÀI CHÍNH & TỪ ĐƯỜNG TỔ'),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  eventName,
                  style: pw.TextStyle(
                    font: italicFont,
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Divider(thickness: 1, color: PdfColors.brown),
            pw.SizedBox(height: 10),
          ],
        ),
        build: (context) => [
          // Tiêu đề chính
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  appTr('SỔ CÁI ĐỐI SOÁT CÔNG ĐỨC & ĐÓNG GÓP'),
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 16,
                    color: PdfColors.brown900,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  eventName,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 12,
                    color: PdfColors.brown700,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  appTr(
                    'Ngày in sổ: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  ),
                  style: pw.TextStyle(font: italicFont, fontSize: 9.5),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Khối tóm tắt KPI
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                pw.Column(
                  children: [
                    pw.Text(
                      appTr('TỔNG GIAO DỊCH'),
                      style: pw.TextStyle(font: boldFont, fontSize: 9),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      appTr('$totalCount khoản'),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 12,
                        color: PdfColors.brown900,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text(
                      appTr('TIỀN MẶT / CHUYỂN KHOẢN'),
                      style: pw.TextStyle(font: boldFont, fontSize: 9),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      currencyFormatter.format(totalCash),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 12,
                        color: PdfColors.green800,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text(
                      appTr('HIỆN VẬT QUY ĐỔI'),
                      style: pw.TextStyle(font: boldFont, fontSize: 9),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      currencyFormatter.format(totalInKind),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 12,
                        color: PdfColors.amber800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Bảng kê chi tiết
          pw.Text(
            appTr('CHI TIẾT CÁC KHOẢN ĐÓNG GÓP'),
            style: pw.TextStyle(font: boldFont, fontSize: 11),
          ),
          pw.SizedBox(height: 8),

          pw.TableHelper.fromTextArray(
            headers: [
              appTr('Mã GD'),
              appTr('Thời gian'),
              appTr('Người đóng góp / Nội dung'),
              appTr('Hình thức'),
              appTr('Số tiền / Giá trị'),
              appTr('Trạng thái'),
            ],
            headerStyle: pw.TextStyle(font: boldFont, fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.center,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.center,
            },
            data: [
              ...cashReceipts.map(
                (r) => [
                  r.receiptNumber,
                  DateFormat('dd/MM/yyyy HH:mm')
                      .format(r.contributionDate ?? DateTime.now()),
                  '${r.payerMemberName ?? r.payerMemberId}\n(ID: ${r.payerMemberId})',
                  r.paymentMethod.displayName,
                  currencyFormatter.format(r.amount),
                  appTr('Đã hoàn tất'),
                ],
              ),
              ...inKindReceipts.map(
                (r) => [
                  r.receiptNumber,
                  DateFormat('dd/MM/yyyy HH:mm')
                      .format(r.contributionDate ?? DateTime.now()),
                  appTr(
                    '${r.itemName} (${r.quantity} ${r.unit})\nĐóng góp: ${r.payerMemberName ?? r.payerMemberId}',
                  ),
                  appTr('Hiện vật lễ'),
                  '~ ${currencyFormatter.format(r.convertedMonetaryValue)}',
                  r.processingStatus.displayName,
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 28),

          // Khối chứng thực trích xuất tự động (không qua phê duyệt giấy tờ trung gian)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      appTr(
                        'BÁO CÁO TRÍCH XUẤT TỰ ĐỘNG TỪ SỔ CÁI BẤT BIẾN FAMILYFUND',
                      ),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 8.5,
                        color: PdfColors.brown900,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      appTr('Sổ đóng góp • $eventName'),
                      style: pw.TextStyle(
                        font: italicFont,
                        fontSize: 7.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  appTr(
                    'Khóa cố định: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  ),
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 8,
                    color: PdfColors.grey800,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Center(
            child: pw.Text(
              appTr(
                'Chứng từ điện tử được khóa cố định từ Sổ Cái Bất Biến FamilyFund',
              ),
              style: pw.TextStyle(
                font: italicFont,
                fontSize: 8,
                color: PdfColors.grey600,
              ),
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'So_Cai_Doi_Soat_Dong_Gop.pdf',
    );
  }

  /// Xuất file PDF Phiếu Thu & Chứng Nhận Công Đức Điện Tử
  static Future<void> exportReceiptPdf({
    ElectronicReceiptDto? cashReceipt,
    InKindElectronicReceiptDto? inKindReceipt,
    String? clanName,
  }) async {
    final isCash = cashReceipt != null;
    final receiptNumber = isCash
        ? cashReceipt.receiptNumber
        : inKindReceipt!.receiptNumber;
    final bytes = await buildReceiptPdfBytes(
      cashReceipt: cashReceipt,
      inKindReceipt: inKindReceipt,
      clanName: clanName,
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: 'Phieu_Thu_$receiptNumber.pdf',
    );
  }

  static Future<void> downloadReceiptPdf({
    ElectronicReceiptDto? cashReceipt,
    InKindElectronicReceiptDto? inKindReceipt,
    String? clanName,
  }) async {
    final isCash = cashReceipt != null;
    final receiptNumber = isCash
        ? cashReceipt.receiptNumber
        : inKindReceipt!.receiptNumber;
    final bytes = await buildReceiptPdfBytes(
      cashReceipt: cashReceipt,
      inKindReceipt: inKindReceipt,
      clanName: clanName,
    );
    await FileSaver.instance.saveFile(
      name: 'Phieu_Thu_$receiptNumber',
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  static Future<Uint8List> buildReceiptPdfBytes({
    ElectronicReceiptDto? cashReceipt,
    InKindElectronicReceiptDto? inKindReceipt,
    String? clanName,
  }) async {
    final pdf = pw.Document();
    final pdfFonts = await _loadVietnamesePdfFonts();
    final font = pdfFonts.regular;
    final boldFont = pdfFonts.bold;
    final italicFont = pdfFonts.italic;

    final isCash = cashReceipt != null;
    final receiptNumber = isCash
        ? cashReceipt.receiptNumber
        : inKindReceipt!.receiptNumber;
    final eventName = isCash ? cashReceipt.eventName : inKindReceipt!.eventName;
    final payerName = isCash
        ? (cashReceipt.payerMemberName ?? cashReceipt.payerMemberId)
        : (inKindReceipt!.payerMemberName ?? inKindReceipt.payerMemberId);
    final date = isCash
        ? (cashReceipt.contributionDate ?? DateTime.now())
        : (inKindReceipt!.contributionDate ?? DateTime.now());
    final amountText = isCash
        ? currencyFormatter.format(cashReceipt.amount)
        : currencyFormatter.format(inKindReceipt!.convertedMonetaryValue);
    final inWords = isCash
        ? cashReceipt.amountInWords
        : inKindReceipt!.convertedMonetaryValueInWords;
    final headerClanName = (clanName != null && clanName.trim().isNotEmpty)
        ? clanName.trim().toUpperCase()
        : appTr('HỘI ĐỒNG GIA TỘC');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(24),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
          italic: italicFont,
        ),
        build: (context) => pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.brown800, width: 2),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        headerClanName,
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 11,
                          color: PdfColors.brown900,
                        ),
                      ),
                      pw.Text(
                        appTr('BAN QUẢN LÝ TÀI CHÍNH DÒNG HỌ'),
                        style: pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.BarcodeWidget(
                    data: receiptNumber,
                    barcode: pw.Barcode.qrCode(),
                    width: 44,
                    height: 44,
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 1, color: PdfColors.brown),
              pw.SizedBox(height: 10),

              // Tiêu đề
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      isCash
                          ? appTr('BIÊN LAI ĐÓNG GÓP TÀI CHÍNH')
                          : appTr('BIÊN LAI TIẾP NHẬN HIỆN VẬT ĐÓNG GÓP'),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 13,
                        color: PdfColors.brown900,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      appTr('Mã số: $receiptNumber'),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 9,
                        color: PdfColors.brown700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // Thông tin chi tiết
              pw.Text(
                appTr('Sự kiện / Lễ giỗ: $eventName'),
                style: const pw.TextStyle(fontSize: 9.5),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                appTr(
                  'Thời gian ghi nhận: ${DateFormat('dd/MM/yyyy HH:mm').format(date)}',
                ),
                style: const pw.TextStyle(fontSize: 9.5),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                appTr('Người đóng góp: $payerName'),
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 10,
                  color: PdfColors.brown900,
                ),
              ),
              pw.SizedBox(height: 4),
              if (!isCash && inKindReceipt != null) ...[
                pw.Text(
                  appTr(
                    'Hiện vật dâng lễ: ${inKindReceipt.itemName} (${inKindReceipt.quantity} ${inKindReceipt.unit})',
                  ),
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  appTr(
                    'Phương thức định giá: ${inKindReceipt.conversionMethod.displayName}',
                  ),
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
                pw.SizedBox(height: 4),
              ],
              pw.Text(
                appTr('Số tiền / Giá trị quy đổi: $amountText'),
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 11,
                  color: PdfColors.green900,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                color: PdfColors.grey100,
                child: pw.Text(
                  appTr('Bằng chữ: $inWords'),
                  style: pw.TextStyle(font: italicFont, fontSize: 8.5),
                ),
              ),
              pw.SizedBox(height: 16),

              // Chữ ký 2 bên thực tế (Người dâng lễ - Người thu tiền / Thủ quỹ)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Text(
                        appTr('NGƯỜI DÂNG LỄ'),
                        style: pw.TextStyle(font: boldFont, fontSize: 9),
                      ),
                      pw.Text(
                        appTr('(Ký & ghi rõ họ tên)'),
                        style: pw.TextStyle(font: italicFont, fontSize: 7.5),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Text(
                        payerName,
                        style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text(
                        appTr('NGƯỜI THU TIỀN / THỦ QUỸ'),
                        style: pw.TextStyle(font: boldFont, fontSize: 9),
                      ),
                      pw.Text(
                        appTr('(Ký nhận & đóng mộc chứng thực)'),
                        style: pw.TextStyle(font: italicFont, fontSize: 7.5),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Text(
                        appTr('Ban Tiếp Nhận & Thủ Quỹ Dòng Họ'),
                        style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Spacer(),
              pw.Center(
                child: pw.Text(
                  appTr(
                    'Chứng từ điện tử hợp lệ đã ghi nhận vào Sổ cái gia tộc & đối soát 1:1',
                  ),
                  style: pw.TextStyle(
                    font: italicFont,
                    fontSize: 7.5,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return pdf.save();
  }

  /// Xuất file PDF Trích Lục Sổ Vàng Công Đức Nhánh Chi (kèm mộc đỏ gia tộc)
  static Future<void> exportBranchGoldBookPdf({
    required BranchRecursiveContributionDto summary,
    String? clanName,
  }) async {
    final pdf = pw.Document();
    final pdfFonts = await _loadVietnamesePdfFonts();
    final font = pdfFonts.regular;
    final boldFont = pdfFonts.bold;
    final italicFont = pdfFonts.italic;

    final cName = clanName ?? appTr('Sổ đóng góp');
    final eventText = summary.eventName != null && summary.eventName!.isNotEmpty
        ? summary.eventName!
        : (summary.year != null
              ? appTr('Năm ${summary.year}')
              : appTr('Toàn bộ thời gian'));

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
          italic: italicFont,
        ),
        build: (context) => pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.brown900, width: 2.5),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Quốc hiệu & Dòng tộc
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        cName,
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 10,
                          color: PdfColors.brown900,
                        ),
                      ),
                      pw.Text(
                        appTr('BAN KHÁNH TIẾT & TỪ ĐƯỜNG TỔ'),
                        style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                      ),
                      pw.Text(
                        appTr('Sổ ghi nhận đóng góp hằng năm'),
                        style: pw.TextStyle(
                          font: italicFont,
                          fontSize: 8,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        appTr('CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM'),
                        style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                      ),
                      pw.Text(
                        appTr('Độc lập - Tự do - Hạnh phúc'),
                        style: pw.TextStyle(font: italicFont, fontSize: 8),
                      ),
                      pw.Container(
                        width: 80,
                        height: 0.5,
                        color: PdfColors.grey700,
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // Tiêu đề
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      appTr('GIẤY XÁC NHẬN ĐÓNG GÓP'),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 15,
                        color: PdfColors.brown900,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      appTr(
                        'NHÁNH: ${summary.branchName.toUpperCase()} (ĐỜI ${summary.generationLevel ?? '?'})',
                      ),
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 11,
                        color: PdfColors.amber900,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      appTr('Thuộc sự kiện: $eventText'),
                      style: pw.TextStyle(font: italicFont, fontSize: 9),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Bảng thông tin chính
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(6),
                  ),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          appTr('Người đại diện chi nhánh:'),
                          style: pw.TextStyle(font: boldFont, fontSize: 9.5),
                        ),
                        pw.Text(
                          summary.representativeName ?? appTr('Chưa chỉ định'),
                          style: pw.TextStyle(font: boldFont, fontSize: 9.5),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          appTr('Tổng số thành viên trong chi:'),
                          style: pw.TextStyle(fontSize: 9),
                        ),
                        pw.Text(
                          appTr(
                            '${summary.totalRecursiveMemberCount} người (${summary.totalRecursiveContributingMemberCount} người đã đóng góp)',
                          ),
                          style: pw.TextStyle(fontSize: 9),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          appTr('TỔNG MỨC ĐÓNG GÓP ĐỆ QUY (∑):'),
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 11,
                            color: PdfColors.brown900,
                          ),
                        ),
                        pw.Text(
                          currencyFormatter.format(
                            summary.totalRecursiveAmount,
                          ),
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 13,
                            color: PdfColors.brown900,
                          ),
                        ),
                      ],
                    ),
                    if (summary.totalRecursiveAmountInWords != null &&
                        summary.totalRecursiveAmountInWords!.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        appTr(
                          'Bằng chữ: ${summary.totalRecursiveAmountInWords}',
                        ),
                        style: pw.TextStyle(
                          font: italicFont,
                          fontSize: 8.5,
                          color: PdfColors.brown800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // Bảng phân rã cơ cấu
              pw.Text(
                appTr('TỔNG HỢP ĐÓNG GÓP CHI TIẾT THEO CHI:'),
                style: pw.TextStyle(font: boldFont, fontSize: 9.5),
              ),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey400,
                  width: 0.5,
                ),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          appTr('Hạng Mục Thành Phần'),
                          style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          appTr('Chi Tiết Quy Đổi'),
                          style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          appTr('Số Tiền (VNĐ)'),
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          appTr('Tỷ Lệ'),
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                        ),
                      ),
                    ],
                  ),
                  // Dòng tự thân
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          appTr(
                            'Đóng góp trực tiếp (Tự thân chi)\n${summary.directMemberCount} thành viên',
                          ),
                          style: pw.TextStyle(font: boldFont, fontSize: 8),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          appTr(
                            'Tiền mặt: ${currencyFormatter.format(summary.directCashAmount)}\nHiện vật: ${currencyFormatter.format(summary.directInKindAmount)}',
                          ),
                          style: pw.TextStyle(fontSize: 7.5),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          currencyFormatter.format(summary.directTotalAmount),
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          '${summary.directPercentage.toStringAsFixed(1)}%',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                  // Các nhánh con
                  ...summary.childBranches.map(
                    (child) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(5),
                          child: pw.Text(
                            appTr(
                              '${child.branchName} (Đời ${child.generationLevel ?? '?'})\nĐại diện: ${child.representativeName ?? '—'}',
                            ),
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(5),
                          child: pw.Text(
                            appTr(
                              'Tự thân: ${currencyFormatter.format(child.directTotalAmount)}\nCộng dồn con: ${currencyFormatter.format(child.descendantsTotalAmount)}',
                            ),
                            style: pw.TextStyle(fontSize: 7.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(5),
                          child: pw.Text(
                            currencyFormatter.format(
                              child.totalRecursiveAmount,
                            ),
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(5),
                          child: pw.Text(
                            summary.totalRecursiveAmount > 0
                                ? '${((child.totalRecursiveAmount / summary.totalRecursiveAmount) * 100).toStringAsFixed(1)}%'
                                : '0.0%',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.Spacer(),

              // Chữ ký & Mộc đỏ gia tộc
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        appTr('ĐẠI DIỆN CHI NHÁNH'),
                        style: pw.TextStyle(font: boldFont, fontSize: 9),
                      ),
                      pw.Text(
                        appTr('(Ký & ghi rõ họ tên)'),
                        style: pw.TextStyle(font: italicFont, fontSize: 7.5),
                      ),
                      pw.SizedBox(height: 35),
                      pw.Text(
                        summary.representativeName ?? summary.branchName,
                        style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                      ),
                    ],
                  ),
                  pw.Stack(
                    alignment: pw.Alignment.center,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          pw.Text(
                            appTr('TM. HỘI ĐỒNG GIA TỘC'),
                            style: pw.TextStyle(font: boldFont, fontSize: 9),
                          ),
                          pw.Text(
                            appTr('TRƯỞNG TỘC & THỦ QUỸ'),
                            style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                          ),
                          pw.SizedBox(height: 35),
                          pw.Text(
                            appTr('Ban Khánh Tiết Từ Đường'),
                            style: pw.TextStyle(font: boldFont, fontSize: 8.5),
                          ),
                        ],
                      ),
                      // Con dấu tròn đỏ
                      pw.Container(
                        width: 65,
                        height: 65,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(
                            color: PdfColors.red800,
                            width: 1.5,
                          ),
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            appTr('${cName.toUpperCase()}\n★ DẤU ĐỎ ★'),
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 6.5,
                              color: PdfColors.red800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  appTr(
                    'Văn bản xác nhận từ Hệ thống Quản trị Gia phả & Sổ đóng góp công đức dòng họ',
                  ),
                  style: pw.TextStyle(
                    font: italicFont,
                    fontSize: 7.5,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Trich_Luc_So_Vang_${summary.branchId}.pdf',
    );
  }
}
