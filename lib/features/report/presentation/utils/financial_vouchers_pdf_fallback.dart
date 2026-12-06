import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/financial_vouchers_report_models.dart';

/// Trình dựng tệp PDF/CSV dự phòng cho Báo cáo Chứng từ Tài chính Sự kiện khi thiết bị offline.
class FinancialVouchersPdfFallback {
  FinancialVouchersPdfFallback._();

  static final NumberFormat _moneyFmt = NumberFormat('#,##0', 'vi_VN');

  static Future<Uint8List> buildPdf(FinancialVouchersReportModel report) async {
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
                  text('BÁO CÁO CHỨNG TỪ TÀI CHÍNH SỰ KIỆN'),
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 15,
                    color: PdfColors.brown900,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  text(report.event.eventName),
                  style: pw.TextStyle(font: bold, fontSize: 11),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  text(
                    'Tổng thu: ${_moneyFmt.format(s.totalIncome.round())} VND • '
                    'Tổng chi tất toán: ${_moneyFmt.format(s.totalExpense.round())} VND • '
                    'Chờ đối soát: ${_moneyFmt.format(s.pendingExpense.round())} VND • '
                    'Cân đối (${s.statusEnum.displayName}): ${_moneyFmt.format(s.balance.round())} VND',
                  ),
                  style: const pw.TextStyle(fontSize: 9.5),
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
              text('Loại'),
              text('Mã phiếu'),
              text('Ngày lập'),
              text('Người liên quan'),
              text('Số tiền (VND)'),
              text('Trạng thái tất toán'),
              text('Hạng mục / Ghi chú'),
            ],
            data: [
              for (final v in report.vouchers)
                [
                  text(v.voucherTypeLabel),
                  text(v.voucherCode),
                  text(v.formattedIssuedDateOnly),
                  text(v.relatedPersonName),
                  _moneyFmt.format(v.amount.round()),
                  text(v.statusLabel),
                  text(
                    [
                      if (v.referenceLabel != null) v.referenceLabel!,
                      if (v.notes != null) v.notes!,
                    ].join(' — '),
                  ),
                ],
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }

  static Uint8List buildCsv(FinancialVouchersReportModel report) {
    final buffer = StringBuffer();
    buffer.writeln(
      '\uFEFFLoại chứng từ,Mã phiếu,Ngày lập,Người liên quan,Số tiền (VND),Đã tất toán,Trạng thái,Hạng mục,Ghi chú',
    );
    for (final v in report.vouchers) {
      buffer.writeln(
        '"${_csvEscape(v.voucherTypeLabel)}",'
        '"${_csvEscape(v.voucherCode)}",'
        '"${_csvEscape(v.formattedIssuedAt)}",'
        '"${_csvEscape(v.relatedPersonName)}",'
        '${v.amount.toStringAsFixed(0)},'
        '${v.settled ? 'Đã tất toán' : 'Chưa tất toán'},'
        '"${_csvEscape(v.statusLabel)}",'
        '"${_csvEscape(v.referenceLabel ?? '')}",'
        '"${_csvEscape(v.notes ?? '')}"',
      );
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  static String _csvEscape(String input) => input.replaceAll('"', '""');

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
