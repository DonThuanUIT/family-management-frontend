import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/annual_fund_flow_report_models.dart';

/// Trình dựng tệp PDF/CSV dự phòng cho Báo cáo Sức khỏe Tài chính Dòng họ khi offline (US-71).
class AnnualFundFlowPdfFallback {
  AnnualFundFlowPdfFallback._();

  static final NumberFormat _moneyFmt = NumberFormat('#,##0', 'vi_VN');

  static Future<Uint8List> buildPdf(AnnualFundFlowReportModel report) async {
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
    final s = report.summary;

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
                  text('BÁO CÁO SỨC KHỎE TÀI CHÍNH DÒNG HỌ'),
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 15,
                    color: PdfColors.brown900,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  text(
                    'Tổng hợp ${s.yearCount} năm • '
                    'Số dư cuối kỳ: ${_moneyFmt.format(s.closingBalance.round())} VND • '
                    '${s.consistent ? 'Khớp sổ cái SHA-256' : 'Phát hiện chênh lệch sổ cái'}',
                  ),
                  style: pw.TextStyle(font: bold, fontSize: 10),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            text('1. Bảng cân đối tài chính nhiều năm'),
            style: pw.TextStyle(font: bold, fontSize: 11),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(font: bold, fontSize: 8.5),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: [
              text('Năm'),
              text('Đầu kỳ'),
              text('Thặng dư SK'),
              text('Tổng thu'),
              text('Chi việc lớn'),
              text('Tổng chi'),
              text('Cuối kỳ'),
              text('Khớp sổ cái'),
            ],
            data: [
              for (final y in report.years)
                [
                  '${y.year}',
                  _moneyFmt.format(y.openingBalance.round()),
                  _moneyFmt.format(y.eventSurplusTotal.round()),
                  _moneyFmt.format(y.totalIncome.round()),
                  _moneyFmt.format(y.commonFundExpense.round()),
                  _moneyFmt.format(y.totalExpense.round()),
                  _moneyFmt.format(y.closingBalance.round()),
                  text(y.consistent ? 'Khớp' : 'Lệch'),
                ],
            ],
          ),
          if (report.balanceTrend.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              text('2. Biến động số dư Quỹ chung theo tháng'),
              style: pw.TextStyle(font: bold, fontSize: 11),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(font: bold, fontSize: 8.5),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
              ),
              headers: [
                text('Kỳ (YYYY-MM)'),
                text('Thu trong tháng'),
                text('Chi trong tháng'),
                text('Số dư cuối tháng'),
              ],
              data: [
                for (final p in report.balanceTrend)
                  [
                    p.period,
                    _moneyFmt.format(p.income.round()),
                    _moneyFmt.format(p.expense.round()),
                    _moneyFmt.format(p.closingBalance.round()),
                  ],
              ],
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static Uint8List buildCsv(AnnualFundFlowReportModel report) {
    final buffer = StringBuffer();
    buffer.writeln(
      '\uFEFFNăm,Số dư đầu kỳ,Thặng dư sự kiện,Điều chỉnh kiểm toán,Tổng thu quỹ,Chi việc lớn,Tổng chi,Số dư cuối kỳ,Số sự kiện,Số bút toán,Đã chốt sổ,Khớp sổ cái',
    );
    for (final y in report.years) {
      buffer.writeln(
        '${y.year},'
        '${y.openingBalance.toStringAsFixed(0)},'
        '${y.eventSurplusTotal.toStringAsFixed(0)},'
        '${y.adjustmentTotal.toStringAsFixed(0)},'
        '${y.totalIncome.toStringAsFixed(0)},'
        '${y.commonFundExpense.toStringAsFixed(0)},'
        '${y.totalExpense.toStringAsFixed(0)},'
        '${y.closingBalance.toStringAsFixed(0)},'
        '${y.eventCount},'
        '${y.entryCount},'
        '${y.sealed ? 'Đã chốt sổ' : 'Chưa chốt'},'
        '${y.consistent ? 'Khớp sổ cái' : 'Lệch sổ cái'}',
      );
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  static String _toAscii(String input) {
    const viet =
        'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ'
        'ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴÈÉẸẺẼÊỀẾỆỂỄÌÍỊỈĨÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠÙÚỤỦŨƯỪỨỰỬỮỲÝỴỶỸĐ•₫—';
    const latin =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd'
        'AAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD-d-';
    final map = <String, String>{};
    for (var i = 0; i < viet.length; i++) {
      map[viet[i]] = latin[i];
    }
    return input.split('').map((ch) => map[ch] ?? ch).join();
  }
}
