import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/branch_contributions_report_models.dart';

/// Trình dựng tệp PDF/CSV dự phòng cho Báo cáo Đóng góp theo Nhánh khi thiết bị offline.
class BranchContributionsPdfFallback {
  BranchContributionsPdfFallback._();

  static final NumberFormat _moneyFmt = NumberFormat('#,##0', 'vi_VN');

  static Future<Uint8List> buildPdf(
    BranchContributionsReportModel report,
  ) async {
    pw.Font? regular;
    pw.Font? bold;
    bool useAsciiFallback = false;

    try {
      regular = await PdfGoogleFonts.robotoRegular();
      bold = await PdfGoogleFonts.robotoBold();
      if (!regular.fontName.toLowerCase().contains('roboto') ||
          !bold.fontName.toLowerCase().contains('roboto')) {
        useAsciiFallback = true;
      }
    } catch (_) {
      regular = pw.Font.helvetica();
      bold = pw.Font.helveticaBold();
      useAsciiFallback = true;
    }

    String text(String input) => useAsciiFallback ? _toAscii(input) : input;
    final ordered = report.buildHierarchyOrder();

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (context) => [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  text('BÁO CÁO ĐÓNG GÓP THEO NHÁNH GIA ĐÌNH'),
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 15,
                    color: PdfColors.brown900,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  text(
                    'Tổng phạm vi: ${_moneyFmt.format(report.summary.clanTotalAmount.round())} VND '
                    '(Tiền mặt: ${_moneyFmt.format(report.summary.clanCashAmount.round())} • '
                    'Hiện vật: ${_moneyFmt.format(report.summary.clanInKindAmount.round())})',
                  ),
                  style: pw.TextStyle(font: bold, fontSize: 10),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(font: bold, fontSize: 8.5),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: [
              text('Hạng'),
              text('Chi / Nhánh'),
              text('Đời'),
              text('Trực tiếp (VND)'),
              text('Nhánh con (VND)'),
              text('Tổng đệ quy (VND)'),
              text('Tiền mặt'),
              text('Hiện vật'),
              text('Tỷ trọng (%)'),
            ],
            data: [
              for (final b in ordered)
                [
                  '#${b.rank}',
                  text('${'  ' * b.depth}${b.branchName}'),
                  b.generationLevel != null ? '${b.generationLevel}' : '',
                  _moneyFmt.format(b.directTotalAmount.round()),
                  _moneyFmt.format(b.descendantsTotalAmount.round()),
                  _moneyFmt.format(b.recursiveTotalAmount.round()),
                  _moneyFmt.format(b.recursiveCashAmount.round()),
                  _moneyFmt.format(b.recursiveInKindAmount.round()),
                  b.formattedSharePercent,
                ],
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }

  static Uint8List buildCsv(BranchContributionsReportModel report) {
    final buffer = StringBuffer();
    buffer.writeln(
      '\uFEFFHạng,Mã nhánh,Tên chi/nhánh,Đời,Cấp sâu,Đóng góp trực tiếp,Đóng góp nhánh con,Tổng đệ quy,Tiền mặt (đệ quy),Hiện vật (đệ quy),Tỷ trọng (%)',
    );
    for (final b in report.buildHierarchyOrder()) {
      buffer.writeln(
        '${b.rank},'
        '"${_csvEscape(b.branchId)}",'
        '"${_csvEscape(b.branchName)}",'
        '${b.generationLevel ?? ''},'
        '${b.depth},'
        '${b.directTotalAmount.toStringAsFixed(0)},'
        '${b.descendantsTotalAmount.toStringAsFixed(0)},'
        '${b.recursiveTotalAmount.toStringAsFixed(0)},'
        '${b.recursiveCashAmount.toStringAsFixed(0)},'
        '${b.recursiveInKindAmount.toStringAsFixed(0)},'
        '${b.sharePercent.toStringAsFixed(2)}',
      );
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  static String _csvEscape(String input) => input.replaceAll('"', '""');

  static String _toAscii(String input) {
    const viet =
        'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ'
        'ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴÈÉẸẺẼÊỀẾỆỂỄÌÍỊỈĨÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠÙÚỤỦŨƯỪỨỰỬỮỲÝỴỶỸĐ•₫';
    const latin =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd'
        'AAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD-d';
    final map = <String, String>{};
    for (var i = 0; i < viet.length; i++) {
      map[viet[i]] = latin[i];
    }
    return input.split('').map((ch) => map[ch] ?? ch).join();
  }
}
