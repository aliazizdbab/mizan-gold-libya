import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/merchant_models.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';

class MerchantHubScreen extends StatefulWidget {
  const MerchantHubScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MerchantHubScreen> createState() => _MerchantHubScreenState();
}

class _MerchantHubScreenState extends State<MerchantHubScreen> {
  final GlobalKey _priceBoardKey = GlobalKey();
  final GlobalKey _receiptCardKey = GlobalKey();
  final TextEditingController _customerCtrl = TextEditingController();

  @override
  void dispose() {
    _customerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(
                icon: const Icon(Icons.dashboard_customize_rounded, size: 18),
                text: s.t('لوحة الأسعار', 'Price Board'),
              ),
              Tab(
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
                text: s.t('إيصال / عرض سعر', 'Quote & PDF'),
              ),
              Tab(
                icon: const Icon(Icons.layers_rounded, size: 18),
                text: s.t('قوالب الهوامش', 'Templates'),
              ),
              Tab(
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                text: s.t('دفتر الصفقات', 'Ledger'),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPriceBoardTab(context, s),
                _buildReceiptTab(context, s),
                _buildTemplatesTab(context, s),
                _buildLedgerTab(context, s),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceBoardTab(BuildContext context, AppStrings s) {
    final c = widget.controller;
    final shop = c.shopProfile;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await c.exporter.shareWidgetAsPng(
                      boundaryKey: _priceBoardKey,
                      fileName: 'mizan_daily_board.png',
                      text: '${shop.shopName} — لوحة أسعار الذهب اليومية',
                    );
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.image_rounded, size: 18),
                label: Text(s.t('مشاركة كصورة PNG', 'Share PNG')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => c.exporter.shareDailyPriceBoardPdf(
                  shop: shop,
                  market: c.market,
                  precisionMode: c.settings.precisionMode,
                  spreadConfig: c.settings.spreadConfig,
                ),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: Text(s.t('مشاركة PDF', 'Share PDF')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: () => _showEditShopProfileDialog(context, s),
            icon: const Icon(Icons.store_rounded, size: 17),
            label: Text(s.t('تعديل بيانات المحل', 'Edit Shop Info')),
          ),
        ),
        const SizedBox(height: 6),
        RepaintBoundary(
          key: _priceBoardKey,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF17140D), Color(0xFF0C0D12)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.goldPrimary.withValues(alpha: 0.75),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/icon/app_icon.png',
                        width: 44,
                        height: 44,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shop.shopName,
                            style: const TextStyle(
                              color: AppColors.goldBright,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${shop.city}${shop.phone.isNotEmpty ? ' • ${shop.phone}' : ''}',
                            style: const TextStyle(
                              color: Color(0xFFD2D5E0),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'XAU: \$${AppFormatters.money(c.market.goldOunceUsd)}',
                        style: const TextStyle(
                          color: AppColors.goldBright,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'USD: ${AppFormatters.money(c.market.activeUsdLyd)} د.ل',
                        style: const TextStyle(
                          color: AppColors.emerald,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        AppFormatters.dateTimeShort(c.market.lastUpdated),
                        style: const TextStyle(
                          color: Color(0xFF9EA3B5),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(s.t('العيار', 'Karat'),
                          style: const TextStyle(
                              color: Color(0xFF9EA3B5),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(s.t('المسبوك', 'Spot'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Color(0xFF9EA3B5),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(s.t('نظيف', 'Clean'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Color(0xFF9EA3B5),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(s.t('كسر', 'Scrap'),
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                              color: Color(0xFF9EA3B5),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const Divider(color: Color(0xFF2F3242), height: 18),
                ...KaratPreset.values.map((k) {
                  final q = c.engine.calculateScrapQuote(
                    ounceUsd: c.market.goldOunceUsd,
                    usdLyd: c.market.activeUsdLyd,
                    purity: PuritySpec.fromPreset(k),
                    precisionMode: c.settings.precisionMode,
                    spreadConfig: c.settings.spreadConfig,
                  );
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            s.isArabic ? 'عيار ${k.karat}' : '${k.karat}K',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            AppFormatters.money(q.spotGramLyd),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.goldBright,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            AppFormatters.money(q.cleanPieceGramLyd),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.sky,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            AppFormatters.money(q.goodGramLyd),
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              color: AppColors.emerald,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(color: Color(0xFF2F3242), height: 20),
                Text(
                  shop.footerNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF9EA3B5),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptTab(BuildContext context, AppStrings s) {
    final c = widget.controller;
    final cart = c.cartSummary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('مولّد إيصال / عرض سعر تقديري',
                    'Quote / Estimate Receipt Builder'),
                subtitle: s.t(
                  'يعرض قطع السلة الحالية ويصدرها كـ PDF أو صورة PNG جاهزة للواتساب',
                  'Generates a printable PDF or WhatsApp PNG from your active cart',
                ),
                icon: Icons.receipt_long_rounded,
              ),
              TextField(
                controller: _customerCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: s.t('اسم العميل (اختياري)', 'Customer Name (Optional)'),
                ),
              ),
              const SizedBox(height: 12),
              if (cart.pieces.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        s.t('السلة فارغة حالياً — أضف قطعاً من تبويب «الحاسبات ← القطعة والسلة» لإنشاء الإيصال.',
                            'Your cart is empty — add pieces in Calculators → Piece & Cart.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => c.selectTab(1),
                        icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                        label: Text(s.t('الانتقال لإضافة قطع', 'Go to Piece Cart')),
                      ),
                    ],
                  ),
                )
              else ...[
                RepaintBoundary(
                  key: _receiptCardKey,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14151B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.7)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.shopProfile.shopName,
                          style: const TextStyle(
                            color: AppColors.goldBright,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${s.t('عرض سعر تقديري', 'Estimate Receipt')} • ${AppFormatters.dateTimeShort(DateTime.now())}',
                          style: const TextStyle(
                              color: Color(0xFFB5B9C9), fontSize: 11),
                        ),
                        if (_customerCtrl.text.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${s.t('العميل', 'Customer')}: ${_customerCtrl.text.trim()}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                          ),
                        const Divider(color: Color(0xFF2B2E3C), height: 18),
                        ...cart.pieces.map(
                          (p) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${p.item.title} (${AppFormatters.grams(p.netWeightGrams)}غ)',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 12),
                                  ),
                                ),
                                Text(
                                  '${AppFormatters.money(p.netTotalLyd)} د.ل',
                                  style: const TextStyle(
                                    color: AppColors.goldBright,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(color: Color(0xFF2B2E3C), height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              s.t('الإجمالي الصافي', 'Net Total'),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${AppFormatters.money(cart.totalNetLyd)} ${s.lyd}',
                              style: const TextStyle(
                                color: AppColors.goldBright,
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '≈ \$${AppFormatters.money(cart.totalNetUsd)} USD  |  ${AppFormatters.grams(cart.totalNetGrams)} ${s.gram}',
                          style: const TextStyle(
                              color: Color(0xFF9EA3B5), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => c.exporter.shareCartReceiptPdf(
                          shop: c.shopProfile,
                          cart: cart,
                          market: c.market,
                          customerName: _customerCtrl.text,
                        ),
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                        label: Text(s.t('تصدير PDF', 'Export PDF')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => c.exporter.shareWidgetAsPng(
                          boundaryKey: _receiptCardKey,
                          fileName: 'mizan_receipt.png',
                          text:
                              '${c.shopProfile.shopName} — عرض سعر تقديري: ${AppFormatters.money(cart.totalNetLyd)} د.ل',
                        ),
                        icon: const Icon(Icons.image_rounded, size: 18),
                        label: Text(s.t('مشاركة كصورة', 'Share PNG')),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTemplatesTab(BuildContext context, AppStrings s) {
    final c = widget.controller;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        SectionHeader(
          title: s.t('قوالب هوامش الشراء والبيع المخصصة',
              'Custom Buy/Sell Spread Templates'),
          subtitle: s.t(
            'ثبّت هوامشك لكل عيار وحالة قطعة (كسر / حاجة نظيفة / بيع جديد)',
            'Configure reusable margins per karat and piece condition',
          ),
          icon: Icons.layers_rounded,
          trailing: ElevatedButton.icon(
            onPressed: () => _showAddTemplateDialog(context, s),
            icon: const Icon(Icons.add, size: 18),
            label: Text(s.t('قالب جديد', 'New')),
          ),
        ),
        ...c.templates.map((tpl) {
          final quote = c.engine.calculateScrapQuote(
            ounceUsd: c.market.goldOunceUsd,
            usdLyd: c.market.activeUsdLyd,
            purity: PuritySpec.fromPreset(tpl.karat),
            precisionMode: c.settings.precisionMode,
            spreadConfig: c.settings.spreadConfig,
          );
          final double effectiveRate;
          if (tpl.isBuyScrap) {
            effectiveRate = tpl.unit == SpreadUnit.percentage
                ? quote.spotGramLyd * (1.0 - tpl.value / 100.0)
                : quote.spotGramLyd - tpl.value;
          } else {
            effectiveRate = tpl.unit == SpreadUnit.percentage
                ? quote.spotGramLyd * (1.0 + tpl.value / 100.0)
                : quote.spotGramLyd + tpl.value;
          }
          final sign = tpl.isBuyScrap ? '-' : '+';
          final unitStr = tpl.unit == SpreadUnit.percentage ? '%' : ' ${s.lyd}';
          return GoldCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: (tpl.isBuyScrap
                          ? AppColors.emerald
                          : AppColors.goldPrimary)
                      .withValues(alpha: 0.18),
                  child: Icon(
                    tpl.isBuyScrap
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    color: tpl.isBuyScrap
                        ? AppColors.emerald
                        : AppColors.goldBright,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tpl.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        '${tpl.karat.karat}K • $sign${tpl.value.toStringAsFixed(1)}$unitStr'
                        '${tpl.notes.isNotEmpty ? ' • ${tpl.notes}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${AppFormatters.money(effectiveRate)} ${s.lyd}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldBright,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () => c.deleteTemplate(tpl.id),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLedgerTab(BuildContext context, AppStrings s) {
    final c = widget.controller;
    double totalBought = 0;
    double totalSold = 0;
    double totalProfit = 0;
    double totalGrams = 0;
    for (final tx in c.ledger) {
      if (tx.dealType == DealType.buyScrap) {
        totalBought += tx.totalLyd;
      } else {
        totalSold += tx.totalLyd;
      }
      totalProfit += tx.estimatedProfitLyd;
      totalGrams += tx.weightGrams;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        SectionHeader(
          title: s.t('دفتر الصفقات اليومي (محلي SQLite)', 'Daily Deals Ledger'),
          subtitle: s.t(
            'سجل عمليات الشراء والبيع لحساب حجم التداول وهامش الربح التقديري',
            'Track buy/sell deals and estimated margin locally on device',
          ),
          icon: Icons.menu_book_rounded,
          trailing: ElevatedButton.icon(
            onPressed: () => _showAddLedgerDialog(context, s),
            icon: const Icon(Icons.add, size: 18),
            label: Text(s.t('تسجيل صفقة', 'Add Deal')),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: MetricBadge(
                label: s.t('مشتريات كسر', 'Scrap Bought'),
                value: '${AppFormatters.money(totalBought, compact: true)} ${s.lyd}',
                accentColor: AppColors.sky,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricBadge(
                label: s.t('مبيعات ذهب', 'Gold Sold'),
                value: '${AppFormatters.money(totalSold, compact: true)} ${s.lyd}',
                accentColor: AppColors.goldPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: MetricBadge(
                label: s.t('صافي الربح التقديري', 'Est. Net Margin'),
                value: '${AppFormatters.money(totalProfit)} ${s.lyd}',
                accentColor:
                    totalProfit >= 0 ? AppColors.emerald : AppColors.crimson,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricBadge(
                label: s.t('إجمالي الأوزان المتداولة', 'Total Weight'),
                value: '${AppFormatters.grams(totalGrams)} ${s.gram}',
                subValue: '${c.ledger.length} ${s.t('صفقة', 'deals')}',
                accentColor: AppColors.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (c.ledger.isEmpty)
          GoldCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  s.t('لا توجد صفقات مسجلة بعد — اضغط «تسجيل صفقة» للبدء.',
                      'No deals logged yet — tap Add Deal to record one.'),
                ),
              ),
            ),
          )
        else
          ...c.ledger.map((tx) {
            final isBuy = tx.dealType == DealType.buyScrap;
            return GoldCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: (isBuy
                            ? AppColors.sky
                            : AppColors.emerald)
                        .withValues(alpha: 0.16),
                    child: Icon(
                      isBuy
                          ? Icons.download_rounded
                          : Icons.upload_rounded,
                      color: isBuy ? AppColors.sky : AppColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isBuy ? s.t('شراء كسر', 'Buy Scrap') : s.t('بيع ذهب', 'Sell Gold')} • ${tx.karat.karat}K • ${AppFormatters.grams(tx.weightGrams)} ${s.gram}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        Text(
                          '${AppFormatters.money(tx.agreedGramLyd)} ${s.lyd}/غ  •  ${AppFormatters.dateTimeShort(tx.timestamp)}'
                          '${tx.customerName.isNotEmpty ? ' • ${tx.customerName}' : ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          '${s.t('الهامش/الربح التقديري', 'Est. Margin')}: ${tx.estimatedProfitLyd >= 0 ? '+' : ''}${AppFormatters.money(tx.estimatedProfitLyd)} ${s.lyd}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: tx.estimatedProfitLyd >= 0
                                ? AppColors.emerald
                                : AppColors.crimson,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${AppFormatters.money(tx.totalLyd)} ${s.lyd}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.goldBright,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => c.deleteLedgerTransaction(tx.id),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showEditShopProfileDialog(
      BuildContext context, AppStrings s) async {
    final p = widget.controller.shopProfile;
    final nameCtrl = TextEditingController(text: p.shopName);
    final cityCtrl = TextEditingController(text: p.city);
    final phoneCtrl = TextEditingController(text: p.phone);
    final noteCtrl = TextEditingController(text: p.footerNote);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('بيانات المحل (للوحة والإيصالات)', 'Shop Profile')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: s.t('اسم المحل', 'Shop Name')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cityCtrl,
                decoration: InputDecoration(labelText: s.t('المدينة / السوق', 'City / Souq')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: InputDecoration(labelText: s.t('رقم الهاتف / واتساب', 'Phone')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: s.t('ملاحظة أسفل الإيصال', 'Footer Note')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.t('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              widget.controller.updateShopProfile(
                ShopProfile(
                  shopName: nameCtrl.text.trim().isEmpty
                      ? p.shopName
                      : nameCtrl.text.trim(),
                  city: cityCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  footerNote: noteCtrl.text.trim(),
                ),
              );
              Navigator.pop(ctx);
            },
            child: Text(s.t('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddTemplateDialog(BuildContext context, AppStrings s) async {
    final nameCtrl = TextEditingController();
    final valueCtrl = TextEditingController(text: '1.9');
    final notesCtrl = TextEditingController();
    KaratPreset karat = KaratPreset.k18;
    bool isBuyScrap = true;
    SpreadUnit unit = SpreadUnit.percentage;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(s.t('إضافة قالب هامش جديد', 'Add Spread Template')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: s.t('اسم القالب', 'Name')),
                ),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: true, label: Text(s.t('شراء كسر (-)', 'Buy Scrap (-)'))),
                    ButtonSegment(value: false, label: Text(s.t('بيع جديد (+)', 'Sell (+)'))),
                  ],
                  selected: {isBuyScrap},
                  onSelectionChanged: (v) => setLocal(() => isBuyScrap = v.first),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<KaratPreset>(
                  initialValue: karat,
                  decoration: InputDecoration(labelText: s.t('العيار', 'Karat')),
                  items: KaratPreset.values
                      .map((k) => DropdownMenuItem(value: k, child: Text('${k.karat}K')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => karat = v);
                  },
                ),
                const SizedBox(height: 10),
                SegmentedButton<SpreadUnit>(
                  segments: [
                    ButtonSegment(
                      value: SpreadUnit.percentage,
                      label: Text(s.t('نسبة %', 'Percent %')),
                    ),
                    ButtonSegment(
                      value: SpreadUnit.fixedLydPerGram,
                      label: Text(s.t('ثابت د.ل/غ', 'Fixed LYD/g')),
                    ),
                  ],
                  selected: {unit},
                  onSelectionChanged: (v) => setLocal(() => unit = v.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valueCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: s.t('قيمة الهامش', 'Margin Value')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: InputDecoration(labelText: s.t('ملاحظة', 'Notes')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () {
                final val = double.tryParse(valueCtrl.text.replaceAll(',', '.')) ?? 0;
                widget.controller.addOrUpdateTemplate(
                  SpreadTemplate(
                    id: 'tpl_${DateTime.now().microsecondsSinceEpoch}',
                    name: nameCtrl.text.trim().isEmpty
                        ? '${isBuyScrap ? 'شراء' : 'بيع'} ${karat.karat}K'
                        : nameCtrl.text.trim(),
                    karat: karat,
                    condition: isBuyScrap
                        ? PieceCondition.scrap
                        : PieceCondition.cleanReusable,
                    isBuyScrap: isBuyScrap,
                    unit: unit,
                    value: val,
                    notes: notesCtrl.text.trim(),
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(s.t('حفظ القالب', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddLedgerDialog(BuildContext context, AppStrings s) async {
    DealType dealType = DealType.buyScrap;
    KaratPreset karat = KaratPreset.k18;
    final c = widget.controller;
    double spotFor(KaratPreset k) => c.engine
        .calculateScrapQuote(
          ounceUsd: c.market.goldOunceUsd,
          usdLyd: c.market.activeUsdLyd,
          purity: PuritySpec.fromPreset(k),
          precisionMode: c.settings.precisionMode,
          spreadConfig: c.settings.spreadConfig,
        )
        .spotGramLyd;

    final weightCtrl = TextEditingController(text: '10');
    final agreedCtrl =
        TextEditingController(text: (spotFor(karat) * 0.981).toStringAsFixed(2));
    final customerCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(s.t('تسجيل صفقة في الدفتر', 'Log Deal to Ledger')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<DealType>(
                  segments: [
                    ButtonSegment(
                      value: DealType.buyScrap,
                      label: Text(s.t('شراء كسر', 'Buy Scrap')),
                    ),
                    ButtonSegment(
                      value: DealType.sellGold,
                      label: Text(s.t('بيع ذهب', 'Sell Gold')),
                    ),
                  ],
                  selected: {dealType},
                  onSelectionChanged: (v) => setLocal(() => dealType = v.first),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<KaratPreset>(
                  initialValue: karat,
                  decoration: InputDecoration(labelText: s.t('العيار', 'Karat')),
                  items: KaratPreset.values
                      .map((k) => DropdownMenuItem(value: k, child: Text('${k.karat}K')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setLocal(() {
                        karat = v;
                        agreedCtrl.text = spotFor(v).toStringAsFixed(2);
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: s.t('الوزن (غ)', 'Weight (g)')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: agreedCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: s.t('السعر المتفق عليه للغرام (د.ل)', 'Agreed LYD/g'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: customerCtrl,
                  decoration: InputDecoration(labelText: s.t('اسم العميل', 'Customer')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: InputDecoration(labelText: s.t('ملاحظات', 'Notes')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () {
                final w = double.tryParse(weightCtrl.text.replaceAll(',', '.')) ?? 0;
                final agreed =
                    double.tryParse(agreedCtrl.text.replaceAll(',', '.')) ?? 0;
                if (w <= 0 || agreed <= 0) return;
                final spot = spotFor(karat);
                final total = w * agreed;
                final profit = dealType == DealType.buyScrap
                    ? (spot - agreed) * w
                    : (agreed - spot) * w;
                c.addLedgerTransaction(
                  LedgerTransaction(
                    id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
                    timestamp: DateTime.now(),
                    dealType: dealType,
                    karat: karat,
                    weightGrams: w,
                    agreedGramLyd: agreed,
                    spotGramLyd: spot,
                    totalLyd: total,
                    estimatedProfitLyd: profit,
                    paymentMode: c.market.activeFxMode,
                    customerName: customerCtrl.text.trim(),
                    notes: notesCtrl.text.trim(),
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(s.t('تسجيل', 'Record')),
            ),
          ],
        ),
      ),
    );
  }
}
