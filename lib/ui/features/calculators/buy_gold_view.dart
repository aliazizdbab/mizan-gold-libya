import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/calculation_models.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';

class BuyGoldView extends StatefulWidget {
  const BuyGoldView({super.key, required this.controller});

  final AppController controller;

  @override
  State<BuyGoldView> createState() => _BuyGoldViewState();
}

class _BuyGoldViewState extends State<BuyGoldView> {
  KaratPreset _karat = KaratPreset.k18;
  CraftsmanshipMode _craftMode = CraftsmanshipMode.fixedLydPerGram;
  final _weightCtrl = TextEditingController(text: '10.0');
  final _craftCtrl = TextEditingController(text: '45.0');
  final _marginCtrl = TextEditingController(text: '0.0');

  // Shop Comparator
  final _shopNameCtrl = TextEditingController();
  final _shopTotalCtrl = TextEditingController();
  final List<ShopComparisonEntry> _shops = [];

  @override
  void dispose() {
    _weightCtrl.dispose();
    _craftCtrl.dispose();
    _marginCtrl.dispose();
    _shopNameCtrl.dispose();
    _shopTotalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;
    final quote = c.engine.calculateScrapQuote(
      ounceUsd: c.market.goldOunceUsd,
      usdLyd: c.market.activeUsdLyd,
      purity: PuritySpec.fromPreset(_karat),
      precisionMode: c.settings.precisionMode,
      spreadConfig: c.settings.spreadConfig,
    );

    final weight = double.tryParse(_weightCtrl.text.replaceAll(',', '.')) ?? 0;
    final craftVal = double.tryParse(_craftCtrl.text.replaceAll(',', '.')) ?? 0;
    final marginPct =
        double.tryParse(_marginCtrl.text.replaceAll(',', '.')) ?? 0;

    final purchase = c.engine.calculatePurchase(
      spotGramLyd: quote.spotGramLyd,
      usdLyd: c.market.activeUsdLyd,
      weightGrams: weight,
      craftsmanshipMode: _craftMode,
      craftsmanshipValue: craftVal,
      storeMarginPercent: marginPct,
    );

    final sortedShops = [..._shops]
      ..sort((a, b) => a.effectiveGramLyd.compareTo(b.effectiveGramLyd));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('حاسبة شراء الذهب الجديد والمستعمل',
                    'Buy New / Used Gold Calculator'),
                subtitle: s.t(
                  'احسب التكلفة الفعلية للغرام مع المصنعية وهامش المحل',
                  'Calculate effective gram price with craftsmanship & store margin',
                ),
                icon: Icons.shopping_cart_checkout_rounded,
              ),
              Wrap(
                spacing: 8,
                children: KaratPreset.values
                    .map(
                      (k) => ChoiceChip(
                        label: Text('${k.karat}K'),
                        selected: _karat == k,
                        onSelected: (_) => setState(() => _karat = k),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              SegmentedButton<CraftsmanshipMode>(
                segments: [
                  ButtonSegment(
                    value: CraftsmanshipMode.fixedLydPerGram,
                    label: Text(s.t('د.ل / غرام', 'LYD / g')),
                  ),
                  ButtonSegment(
                    value: CraftsmanshipMode.percentageOfGold,
                    label: Text(s.t('نسبة %', 'Percent %')),
                  ),
                  ButtonSegment(
                    value: CraftsmanshipMode.totalFixedLyd,
                    label: Text(s.t('مصنعية إجمالية', 'Total Fixed')),
                  ),
                ],
                selected: {_craftMode},
                onSelectionChanged: (v) => setState(() => _craftMode = v.first),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weightCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('الوزن (غ)', 'Weight (g)'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _craftCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: _craftMode == CraftsmanshipMode.percentageOfGold
                            ? s.t('المصنعية (%)', 'Craft (%)')
                            : s.t('المصنعية (د.ل)', 'Craft (LYD)'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _marginCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('هامش المحل %', 'Margin %'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: MetricBadge(
                      label: s.t('الإجمالي النهائي', 'Grand Total'),
                      value: '${AppFormatters.money(purchase.grandTotalLyd)} ${s.lyd}',
                      subValue: '\$${AppFormatters.money(purchase.grandTotalUsd)} USD',
                      accentColor: AppColors.goldPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricBadge(
                      label: s.t('سعر الغرام الشامل', 'Effective / Gram'),
                      value:
                          '${AppFormatters.money(purchase.effectiveGramLyd)} ${s.lyd}',
                      subValue:
                          '${s.t('زيادة فوق المسبوك', 'Markup')}: +${purchase.markupOverSpotPercent.toStringAsFixed(1)}%',
                      accentColor: AppColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _RowLine(
                      label: s.t('قيمة الذهب الخام (المسبوك):', 'Raw Gold Spot:'),
                      value:
                          '${AppFormatters.money(purchase.baseGoldTotalLyd)} ${s.lyd}',
                    ),
                    _RowLine(
                      label: s.t('إجمالي المصنعية:', 'Craftsmanship Total:'),
                      value:
                          '${AppFormatters.money(purchase.craftsmanshipTotalLyd)} ${s.lyd} (${AppFormatters.money(purchase.craftsmanshipPerGramLyd)}/${s.gram})',
                    ),
                    if (purchase.storeMarginTotalLyd > 0)
                      _RowLine(
                        label: s.t('هامش المحل:', 'Store Margin:'),
                        value:
                            '${AppFormatters.money(purchase.storeMarginTotalLyd)} ${s.lyd}',
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Multi-Shop Comparison
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('مقارنة عروض عدة محلات', 'Compare Multiple Shops'),
                subtitle: s.t(
                  'أضف سعر كل محل لنفس القطعة ليكشف التطبيق أرخص مصنعية',
                  'Add quotes from different shops to rank the lowest markup',
                ),
                icon: Icons.compare_arrows_rounded,
              ),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _shopNameCtrl,
                      decoration: InputDecoration(
                        labelText: s.t('اسم المحل', 'Shop Name'),
                        hintText: s.t('محل 1 / سوق المشير', 'Shop A'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _shopTotalCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: s.t('الإجمالي د.ل', 'Total LYD'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final total = double.tryParse(
                      _shopTotalCtrl.text.replaceAll(',', '.'),
                    );
                    if (total == null || total <= 0 || weight <= 0) return;
                    final entry = c.engine.evaluateShopBuyOffer(
                      shopName: _shopNameCtrl.text.trim().isEmpty
                          ? '${s.t('محل', 'Shop')} ${_shops.length + 1}'
                          : _shopNameCtrl.text.trim(),
                      weightGrams: weight,
                      offeredTotalLyd: total,
                      spotGramLyd: quote.spotGramLyd,
                    );
                    setState(() {
                      _shops.add(entry);
                      _shopNameCtrl.clear();
                      _shopTotalCtrl.clear();
                    });
                  },
                  icon: const Icon(Icons.add_business_rounded),
                  label: Text(s.t('إضافة عرض محل للمقارنة', 'Add Shop Offer')),
                ),
              ),
              if (sortedShops.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...sortedShops.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final shop = entry.value;
                  final isBest = idx == 0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isBest
                          ? AppColors.emerald.withValues(alpha: 0.12)
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: isBest
                          ? Border.all(
                              color: AppColors.emerald.withValues(alpha: 0.5))
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    shop.shopName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (isBest) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.emerald,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        s.t('الأفضل', 'Best'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${s.t('الغرام الشامل', 'Eff/g')}: ${AppFormatters.money(shop.effectiveGramLyd)} ${s.lyd}  •  '
                                '${s.t('المصنعية المقدرة', 'Est. Craft')}: ${AppFormatters.money(shop.craftsmanshipPerGramLyd)} ${s.lyd}/غ (${AppFormatters.percent(shop.markupPercent, withSign: true)})',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () =>
                              setState(() => _shops.remove(shop)),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RowLine extends StatelessWidget {
  const _RowLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(value,
              style:
                  const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
