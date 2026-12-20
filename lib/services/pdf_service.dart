import 'dart:typed_data';
import 'package:bangla_pdf_fixer/bangla_pdf_fixer.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/bangla_utils.dart';
import '../models/ledger_entry.dart';

class PdfService {
  PdfService._();
  static final PdfService instance = PdfService._();

  Future<Uint8List> buildLedgerPdf({
    required List<LedgerEntry> entries,
    required AppSettings settings,
    required String reportTitle,
    String? filterLabel,
  }) async {
    final regular = await BanglaFontManager.instance.loadAsset(
      'assets/fonts/NotoSansBengali-Regular.ttf',
      name: 'Noto Sans Bengali Regular',
    );
    final bold = await BanglaFontManager.instance.loadAsset(
      'assets/fonts/NotoSansBengali-Bold.ttf',
      name: 'Noto Sans Bengali Bold',
    );
    final latinRegular = await BanglaFontManager.instance.loadAsset(
      'assets/fonts/NotoSans-Regular.ttf',
      name: 'Noto Sans Regular',
    );
    final latinBold = await BanglaFontManager.instance.loadAsset(
      'assets/fonts/NotoSans-Bold.ttf',
      name: 'Noto Sans Bold',
    );

    final typography = BanglaTypography(
      regularFont: regular,
      boldFont: bold,
      fallbackFonts: [latinRegular],
      boldFallbackFonts: [latinBold],
    );

    double totalIncome = 0;
    double totalExpense = 0;
    for (final e in entries) {
      if (e.isIncome) {
        totalIncome += e.amount;
      } else {
        totalExpense += e.amount;
      }
    }
    final balance = totalIncome - totalExpense;
    final useBn = settings.useBanglaDigits;

    final tableRows = entries.map((e) {
      return [
        formatShortDate(e.entryDate, useBanglaDigits: useBn),
        e.isIncome ? 'জমা' : 'খরচ',
        e.category,
        e.paymentMethod,
        e.note.isEmpty ? '-' : e.note,
        '${e.isIncome ? '+' : '-'}${formatCurrency(e.amount, useBanglaDigits: useBn)}',
      ];
    }).toList();

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              BanglaText(
                '${settings.ledgerName} • প্রস্তুত: ${formatShortDate(DateTime.now(), useBanglaDigits: useBn)}',
                style: typography.body(fontSize: 8.5),
              ),
              BanglaText(
                'পৃষ্ঠা ${localizeDigits('${context.pageNumber}', useBanglaDigits: useBn)} / ${localizeDigits('${context.pagesCount}', useBanglaDigits: useBn)}',
                style: typography.body(fontSize: 8.5),
              ),
            ],
          ),
        ),
        build: (context) => [
          BanglaHeader(
            settings.ledgerName,
            style: typography.heading(fontSize: 18),
          ),
          pw.SizedBox(height: 4),
          BanglaParagraph(
            [
              reportTitle,
              if (settings.ownerName.trim().isNotEmpty) 'স্বত্বাধিকারী: ${settings.ownerName.trim()}',
              if (filterLabel != null && filterLabel.isNotEmpty) 'ফিল্টার: $filterLabel',
            ].join('  |  '),
            style: typography.body(fontSize: 9.5),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            children: [
              pw.Expanded(
                child: _summaryBox(
                  label: 'মোট জমা',
                  value: formatCurrency(totalIncome, useBanglaDigits: useBn),
                  color: PdfColors.teal50,
                  borderColor: PdfColors.teal300,
                  typography: typography,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _summaryBox(
                  label: 'মোট খরচ',
                  value: formatCurrency(totalExpense, useBanglaDigits: useBn),
                  color: PdfColors.red50,
                  borderColor: PdfColors.red200,
                  typography: typography,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _summaryBox(
                  label: 'বর্তমান ব্যালেন্স',
                  value: formatCurrency(balance, useBanglaDigits: useBn),
                  color: PdfColors.blueGrey50,
                  borderColor: PdfColors.blueGrey300,
                  typography: typography,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          if (tableRows.isEmpty)
            BanglaParagraph(
              'এই প্রতিবেদনে কোনো লেনদেন পাওয়া যায়নি।',
              style: typography.body(fontSize: 10.5),
            )
          else
            BanglaTable.fromRows(
              font: regular,
              headerFont: bold,
              headerColor: PdfColors.teal50,
              alternateRowColor: PdfColors.grey50,
              headers: const ['তারিখ', 'ধরন', 'ক্যাটাগরি', 'মাধ্যম', 'বিবরণ', 'পরিমাণ'],
              rows: tableRows,
            ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _summaryBox({
    required String label,
    required String value,
    required PdfColor color,
    required PdfColor borderColor,
    required BanglaTypography typography,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: borderColor, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          BanglaText(label, style: typography.body(fontSize: 9)),
          pw.SizedBox(height: 3),
          BanglaText(value, style: typography.style(bold: true, fontSize: 12)),
        ],
      ),
    );
  }

  Future<void> printOrPreview({
    required List<LedgerEntry> entries,
    required AppSettings settings,
    required String reportTitle,
    String? filterLabel,
  }) async {
    await Printing.layoutPdf(
      name: 'cash_khorocher_khata_report.pdf',
      onLayout: (_) => buildLedgerPdf(
        entries: entries,
        settings: settings,
        reportTitle: reportTitle,
        filterLabel: filterLabel,
      ),
    );
  }
}
