import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/contributions_list_report_models.dart';

/// Trình dựng PDF/CSV dự phòng cho Bảng kê công đức khi thiết bị offline.
class ContributionsReportPdfFallback {
  ContributionsReportPdfFallback._();

  static final NumberFormat _moneyFmt = NumberFormat('#,##0', 'vi_VN');
  static final DateFormat _dateTimeFmt = DateFormat('dd/MM/yyyy HH:mm');

  static Future<Uint8List> buildPdf(ContributionsListReportModel report) async {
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
                  text('BẢNG KÊ CÔNG ĐỨC & ĐÓNG GÓP DÒNG HỌ'),
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 15,
                    color: PdfColors.brown900,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  text(
                    'Tổng thu tiền mặt: ${_moneyFmt.format(report.summary.cashTotal.round())} VND • '
                    'Quy đổi hiện vật: ${_moneyFmt.format(report.summary.inKindTotal.round())} VND • '
                    'Tổng cộng: ${_moneyFmt.format(report.summary.grandTotal.round())} VND',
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
              text('STT'),
              text('Người dâng cúng'),
              text('Chi / Nhánh'),
              text('Sự kiện'),
              text('Ngày'),
              text('Loại'),
              text('Chi tiết'),
              text('Biên lai'),
              text('Tổng tiền (VND)'),
            ],
            data: [
              for (var i = 0; i < report.rows.length; i++)
                [
                  '${i + 1}',
                  text(report.rows[i].memberFullName),
                  text(report.rows[i].branchName),
                  text(report.rows[i].eventName),
                  report.rows[i].contributionDate != null
                      ? _dateTimeFmt.format(report.rows[i].contributionDate!)
                      : '',
                  text(report.rows[i].contributionTypeDisplayName),
                  text(
                    report.rows[i].isCash
                        ? report.rows[i].paymentMethodDisplayName
                        : '${report.rows[i].itemName ?? ''} (${report.rows[i].formattedQuantityUnit}) - ${report.rows[i].inKindStatusDisplayName}',
                  ),
                  report.rows[i].receiptNumber ?? '',
                  _moneyFmt.format(report.rows[i].totalMonetaryValue.round()),
                ],
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }

  static Uint8List buildCsv(ContributionsListReportModel report) {
    final buffer = StringBuffer();
    buffer.writeln(
      '\uFEFFSTT,Mã phiếu,Ngày đóng góp,Sự kiện,Người dâng cúng,Chi / Nhánh,Loại,Tiền mặt,Hiện vật,Số lượng & ĐVT,Tình trạng hiện vật,Số biên lai,Tổng tiền (VND)',
    );
    for (var i = 0; i < report.rows.length; i++) {
      final row = report.rows[i];
      final dateStr = row.contributionDate != null
          ? _dateTimeFmt.format(row.contributionDate!)
          : '';
      buffer.writeln(
        '${i + 1},'
        '"${_csvEscape(row.contributionId)}",'
        '"$dateStr",'
        '"${_csvEscape(row.eventName)}",'
        '"${_csvEscape(row.memberFullName)}",'
        '"${_csvEscape(row.branchName)}",'
        '"${_csvEscape(row.contributionTypeDisplayName)}",'
        '${(row.cashAmount ?? 0).toStringAsFixed(0)},'
        '"${_csvEscape(row.itemName ?? '')}",'
        '"${_csvEscape(row.formattedQuantityUnit)}",'
        '"${_csvEscape(row.isInKind ? row.inKindStatusDisplayName : '')}",'
        '"${_csvEscape(row.receiptNumber ?? '')}",'
        '${row.totalMonetaryValue.toStringAsFixed(0)}',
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
