import 'dart:convert';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/utils/formatters.dart';
import '../../domain/models/calculation_models.dart';
import '../../domain/models/market_snapshot.dart';
import '../../domain/models/merchant_models.dart';
import '../../domain/models/metal_models.dart';
import '../../domain/use_cases/gold_pricing_engine.dart';

class ExportService {
  pw.Font? _regularFont;
  pw.Font? _boldFont;

  Future<(pw.Font, pw.Font)> _loadArabicFonts() async {
    if (_regularFont != null && _boldFont != null) {
      return (_regularFont!, _boldFont!);
    }
    final regData =
        await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf');
    final boldData =
        await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf');
    _regularFont = pw.Font.ttf(regData);
    _boldFont = pw.Font.ttf(boldData);
    return (_regularFont!, _boldFont!);
  }

  /// Generates a polished Arabic RTL Quote / Estimate Receipt PDF and opens the
  /// native print/share sheet.
  Future<void> shareCartReceiptPdf({
    required ShopProfile shop,
    required CartSummary cart,
    required MarketSnapshot market,
    String customerName = '',
  }) async {
    final (regular, bold) = await _loadArabicFonts();
    final pdf = pw.Document();
    final fxLabel = switch (market.activeFxMode) {
      FxRateMode.parallelCash => 'موازي كاش',
      FxRateMode.checkTransfer => 'صك / حوالة',
      FxRateMode.official => 'السعر الرسمي',
    };

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#14151B'),
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          shop.shopName,
                          style: pw.TextStyle(
                            color: PdfColor.fromHex('#F3D273'),
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '${shop.city}${shop.phone.isNotEmpty ? ' • ${shop.phone}' : ''}',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'إيصال / عرض سعر تقديري',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          AppFormatters.dateTimeShort(DateTime.now()),
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F7F5F0'),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'الأونصة (XAUUSD): \$${AppFormatters.money(market.goldOunceUsd)}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'الدولار ($fxLabel): ${AppFormatters.money(market.activeUsdLyd)} د.ل',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    if (customerName.trim().isNotEmpty)
                      pw.Text(
                        'العميل: ${customerName.trim()}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                  fontSize: 10,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#9C7A1F'),
                ),
                cellStyle: const pw.TextStyle(fontSize: 9.5),
                cellAlignment: pw.Alignment.center,
                headers: const [
                  'الإجمالي (د.ل)',
                  'سعر الغرام',
                  'الوزن الصافي',
                  'الفصوص/هدر',
                  'العيار',
                  'القطعة',
                ],
                data: cart.pieces.map((p) {
                  return [
                    AppFormatters.money(p.netTotalLyd),
                    AppFormatters.money(p.appliedGramLyd),
                    '${AppFormatters.grams(p.netWeightGrams)} غ',
                    '${AppFormatters.grams(p.item.stoneDeductionGrams)} غ / ${p.item.solderLossPercent.toStringAsFixed(1)}%',
                    p.item.purity.labelAr,
                    p.item.title.isEmpty ? 'قطعة ذهب' : p.item.title,
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColor.fromHex('#D4AF37')),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('إجمالي الوزن الصافي:',
                            style: const pw.TextStyle(fontSize: 11)),
                        pw.Text('${AppFormatters.grams(cart.totalNetGrams)} غرام',
                            style: pw.TextStyle(
                                fontSize: 11, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('الإجمالي الصافي بالدينار الليبي:',
                            style: pw.TextStyle(
                                fontSize: 13, fontWeight: pw.FontWeight.bold)),
                        pw.Text(
                          '${AppFormatters.money(cart.totalNetLyd)} د.ل',
                          style: pw.TextStyle(
                            fontSize: 15,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#9C7A1F'),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('المكافئ بالدولار الأمريكي:',
                            style: const pw.TextStyle(fontSize: 10)),
                        pw.Text('\$${AppFormatters.money(cart.totalNetUsd)}',
                            style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
              pw.Spacer(),
              pw.Divider(color: PdfColors.grey400),
              pw.Text(
                shop.footerNote,
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'تم الإنشاء عبر تطبيق ميزان الذهب ليبيا (Mizan Gold Libya)',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                textAlign: pw.TextAlign.center,
              ),
            ],
          );
        },
      ),
    );

    final bytes = await pdf.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'mizan_quote_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  /// Generates a Daily Price Board PDF for jeweler display / sharing.
  Future<void> shareDailyPriceBoardPdf({
    required ShopProfile shop,
    required MarketSnapshot market,
    required PrecisionMode precisionMode,
    required SpreadConfig spreadConfig,
  }) async {
    final (regular, bold) = await _loadArabicFonts();
    const engine = GoldPricingEngine();
    final pdf = pw.Document();

    final rows = KaratPreset.values.map((k) {
      final q = engine.calculateScrapQuote(
        ounceUsd: market.goldOunceUsd,
        usdLyd: market.activeUsdLyd,
        purity: PuritySpec.fromPreset(k),
        precisionMode: precisionMode,
        spreadConfig: spreadConfig,
      );
      return [
        AppFormatters.money(q.minAcceptableGramLyd),
        AppFormatters.money(q.goodGramLyd),
        AppFormatters.money(q.cleanPieceGramLyd),
        AppFormatters.money(q.spotGramLyd),
        'عيار ${k.karat}',
      ];
    }).toList();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#0B0B0E'),
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Column(
                children: [
                  pw.Text(
                    shop.shopName,
                    style: pw.TextStyle(
                      color: PdfColor.fromHex('#F3D273'),
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'لوحة أسعار الذهب اليومية — ${shop.city}',
                    style: const pw.TextStyle(color: PdfColors.white, fontSize: 12),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'الأونصة: \$${AppFormatters.money(market.goldOunceUsd)}  |  الدولار: ${AppFormatters.money(market.activeUsdLyd)} د.ل  |  ${AppFormatters.dateTimeShort(market.lastUpdated)}',
                    style: const pw.TextStyle(
                      color: PdfColors.grey300,
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 11,
              ),
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#9C7A1F'),
              ),
              cellStyle: const pw.TextStyle(fontSize: 11),
              cellAlignment: pw.Alignment.center,
              headers: const [
                'حد الكسر الأدنى',
                'كسر (سوق)',
                'حاجة نظيفة',
                'المسبوك عالمياً',
                'العيار',
              ],
              data: rows,
            ),
            pw.Spacer(),
            pw.Text(
              shop.footerNote,
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
    );

    final bytes = await pdf.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'mizan_daily_board_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  /// Captures a RepaintBoundary widget as PNG and shares it via WhatsApp/system sheet.
  Future<void> shareWidgetAsPng({
    required GlobalKey boundaryKey,
    required String fileName,
    String text = '',
  }) async {
    final boundary =
        boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw Exception('تعذر التقاط صورة البطاقة حالياً.');
    }
    final image = await boundary.toImage(pixelRatio: 2.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw Exception('تعذر تحويل البطاقة إلى صورة PNG.');
    }
    final pngBytes = byteData.buffer.asUint8List();
    await SharePlus.instance.share(
      ShareParams(
        text: text.isEmpty ? null : text,
        files: [
          XFile.fromData(
            pngBytes,
            mimeType: 'image/png',
            name: fileName,
          ),
        ],
      ),
    );
  }

  /// Shares a JSON backup string as a downloadable/shareable `.json` file.
  Future<void> shareJsonBackup(String jsonContent) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));
    await SharePlus.instance.share(
      ShareParams(
        text: 'نسخة احتياطية — ميزان الذهب ليبيا',
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'application/json',
            name: 'mizan_gold_libya_backup_${DateTime.now().millisecondsSinceEpoch}.json',
          ),
        ],
      ),
    );
  }

  Future<void> sharePlainText(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}
