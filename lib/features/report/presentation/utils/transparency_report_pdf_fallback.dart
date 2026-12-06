import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/event_transparency_report_models.dart';

/// Trình dựng tệp PDF/CSV dự phòng trên client từ đúng dữ liệu [EventTransparencyReportModel]
/// trong trường hợp chế độ offline / demo cục bộ không kết nối backend.
class TransparencyReportPdfFallback {
  TransparencyReportPdfFallback._();

  static final NumberFormat _moneyFmt = NumberFormat('#,##0', 'vi_VN');
  static final DateFormat _dateFmt = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTimeFmt = DateFormat('dd/MM/yyyy HH:mm');

  static Future<Uint8List> buildPdf(EventTransparencyReportModel report) async {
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
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (context) => [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  text('BÁO CÁO THU CHI MINH BẠCH SỰ KIỆN'),
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 15,
                    color: PdfColors.brown900,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  text(report.eventName),
                  style: pw.TextStyle(font: bold, fontSize: 12),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  text(
                    'Trạng thái: ${report.eventStatusDisplayName} • '
                    'Xuất lúc: ${_dateTimeFmt.format(report.generatedAt ?? DateTime.now())}',
                  ),
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Divider(color: PdfColors.brown400),
          pw.SizedBox(height: 8),
          pw.Text(
            text('I. TỔNG HỢP THU CHI'),
            style: pw.TextStyle(font: bold, fontSize: 11.5),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(font: bold, fontSize: 9.5),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: [text('Khoản mục'), text('Số tiền (VND)')],
            data: [
              [
                text(
                  'Tổng thu tiền mặt (${report.cashContributionCount} lượt)',
                ),
                _moneyFmt.format(report.totalCashContribution.round()),
              ],
              [
                text('  - Tiền mặt trực tiếp'),
                _moneyFmt.format(report.cashDirectAmount.round()),
              ],
              [
                text('  - Chuyển khoản ngân hàng'),
                _moneyFmt.format(report.bankTransferAmount.round()),
              ],
              [
                text(
                  'Tổng quy đổi hiện vật (${report.inKindContributionCount} lượt)',
                ),
                _moneyFmt.format(report.totalInKindConvertedValue.round()),
              ],
              [
                text('Tổng thu hợp nhất'),
                _moneyFmt.format(report.totalRevenueValue.round()),
              ],
              [
                text(
                  'Tổng thực chi đã tất toán (${report.actualExpenseCount} khoản)',
                ),
                _moneyFmt.format(report.totalActualExpense.round()),
              ],
              [
                text('Cân đối tiền mặt (${report.balanceStatus.displayName})'),
                _moneyFmt.format(report.surplusOrDeficit.round()),
              ],
              [
                text(
                  'Cân đối tổng hợp (${report.totalBalanceStatus.displayName})',
                ),
                _moneyFmt.format(report.totalSurplusOrDeficit.round()),
              ],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            text('II. CHI TIẾT CÁC KHOẢN CHI ĐÃ TẤT TOÁN'),
            style: pw.TextStyle(font: bold, fontSize: 11.5),
          ),
          pw.SizedBox(height: 6),
          if (report.actualExpenses.isEmpty)
            pw.Text(
              text('Chưa có khoản chi đã tất toán nào.'),
              style: const pw.TextStyle(fontSize: 10),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(font: bold, fontSize: 8.5),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
              ),
              headers: [
                text('STT'),
                text('Hạng mục'),
                text('Người phụ trách'),
                text('Tạm ứng'),
                text('Thực chi'),
                text('Ngày tất toán'),
              ],
              data: [
                for (var i = 0; i < report.actualExpenses.length; i++)
                  [
                    '${i + 1}',
                    text(report.actualExpenses[i].taskName),
                    text(report.actualExpenses[i].recipientMemberName),
                    _moneyFmt.format(
                      report.actualExpenses[i].advanceAmount.round(),
                    ),
                    _moneyFmt.format(
                      report.actualExpenses[i].actualExpenseAmount.round(),
                    ),
                    report.actualExpenses[i].settledAt != null
                        ? _dateFmt.format(report.actualExpenses[i].settledAt!)
                        : '',
                  ],
              ],
            ),
        ],
      ),
    );
    return doc.save();
  }

  static Uint8List buildCsv(EventTransparencyReportModel report) {
    final buffer = StringBuffer();
    buffer.writeln('\uFEFFKhoản mục,Giá trị,Ghi chú');
    buffer.writeln(
      '"Sự kiện","${_csvEscape(report.eventName)}","${_csvEscape(report.eventId)}"',
    );
    buffer.writeln(
      '"Tổng thu tiền mặt",${report.totalCashContribution.toStringAsFixed(0)},"${report.cashContributionCount} lượt"',
    );
    buffer.writeln(
      '"Tiền mặt trực tiếp",${report.cashDirectAmount.toStringAsFixed(0)},""',
    );
    buffer.writeln(
      '"Chuyển khoản ngân hàng",${report.bankTransferAmount.toStringAsFixed(0)},""',
    );
    buffer.writeln(
      '"Tổng quy đổi hiện vật",${report.totalInKindConvertedValue.toStringAsFixed(0)},"${report.inKindContributionCount} lượt"',
    );
    buffer.writeln(
      '"Tổng thu hợp nhất",${report.totalRevenueValue.toStringAsFixed(0)},""',
    );
    buffer.writeln(
      '"Tổng chi thực tế",${report.totalActualExpense.toStringAsFixed(0)},"${report.actualExpenseCount} khoản"',
    );
    buffer.writeln(
      '"Thặng dư / Thâm hụt tiền mặt",${report.surplusOrDeficit.toStringAsFixed(0)},"${report.balanceStatus.code}"',
    );
    buffer.writeln('');
    buffer.writeln(
      'STT,Mã quyết toán,Mã tạm ứng,Hạng mục,Người phụ trách,Tạm ứng,Thực chi,Chênh lệch,Trạng thái,Ngày tất toán,Ghi chú',
    );
    for (var i = 0; i < report.actualExpenses.length; i++) {
      final e = report.actualExpenses[i];
      final dateStr = e.settledAt != null ? _dateFmt.format(e.settledAt!) : '';
      buffer.writeln(
        '${i + 1},'
        '"${_csvEscape(e.settlementVoucherId)}",'
        '"${_csvEscape(e.advanceVoucherId)}",'
        '"${_csvEscape(e.taskName)}",'
        '"${_csvEscape(e.recipientMemberName)}",'
        '${e.advanceAmount.toStringAsFixed(0)},'
        '${e.actualExpenseAmount.toStringAsFixed(0)},'
        '${e.differenceAmount.toStringAsFixed(0)},'
        '"${_csvEscape(e.statusDisplayName)}",'
        '"$dateStr",'
        '"${_csvEscape(e.expenseNotes ?? '')}"',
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
