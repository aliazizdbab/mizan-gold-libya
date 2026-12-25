import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/calculation_models.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';
import '../../core/widgets/price_ticker_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  MetalType _metal = MetalType.gold;
  KaratPreset? _selectedPreset = KaratPreset.k18;
  bool _useCustomFineness = false;
  final TextEditingController _customFinenessCtrl =
      TextEditingController(text: '750');
  final TextEditingController _offerPriceCtrl = TextEditingController();
  final TextEditingController _offerWeightCtrl =
      TextEditingController(text: '10');
  PieceCondition _offerCondition = PieceCondition.scrap;
  bool _showFormulaDetails = true;

  @override
  void dispose() {
    _customFinenessCtrl.dispose();
    _offerPriceCtrl.dispose();
    _offerWeightCtrl.dispose();
    super.dispose();
  }

  PuritySpec _currentPurity() {
    if (_metal != MetalType.gold && !_useCustomFineness) {
      return const PuritySpec(
        labelAr: 'نقي 999',
        labelEn: 'Pure 999',
        purityRatio: 0.999,
        customFineness: 999,
      );
    }
    if (_useCustomFineness) {
      final raw =
          double.tryParse(_customFinenessCtrl.text.replaceAll(',', '.')) ?? 750;
      if (raw <= 24) {
        return PuritySpec.fromCustomKarat(raw);
      }
      return PuritySpec.fromCustomFineness(raw);
    }
    return PuritySpec.fromPreset(_selectedPreset ?? KaratPreset.k18);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;
    final theme = Theme.of(context);
    final purity = _currentPurity();

    final quote = c.engine.calculateScrapQuote(
      ounceUsd: c.market.ounceUsdFor(_metal),
      usdLyd: c.market.activeUsdLyd,
      purity: purity,
      precisionMode: c.settings.precisionMode,
      spreadConfig: c.settings.spreadConfig,
      metal: _metal,
    );

    final offeredPerGram =
        double.tryParse(_offerPriceCtrl.text.replaceAll(',', '.'));
    final offerWeight =
        double.tryParse(_offerWeightCtrl.text.replaceAll(',', '.')) ?? 1.0;
    final evaluation = (offeredPerGram != null && offeredPerGram > 0)
        ? c.engine.evaluateMerchantOffer(
            spotGramLyd: quote.spotGramLyd,
            offeredGramLyd: offeredPerGram,
            spreadConfig: c.settings.spreadConfig,
            weightGrams: offerWeight > 0 ? offerWeight : 1.0,
            condition: _offerCondition,
          )
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        if (c.triggeredAlertBanner != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: AppColors.goldPrimary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                leading: const Icon(Icons.notifications_active_rounded,
                    color: AppColors.goldBright),
                title: Text(
                  c.triggeredAlertBanner!,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: c.dismissAlertBanner,
                ),
              ),
            ),
          ),

        // 1. Interactive Live Ticker
        PriceTickerBar(controller: c, activeMetal: _metal),
        const SizedBox(height: 14),

        // 2. Metal Selector (Gold / Silver / Platinum)
        SegmentedButton<MetalType>(
          segments: [
            ButtonSegment(
              value: MetalType.gold,
              label: Text(s.gold),
              icon: const Icon(Icons.workspace_premium_rounded, size: 18),
            ),
            ButtonSegment(
              value: MetalType.silver,
              label: Text(s.silver),
              icon: const Icon(Icons.blur_circular_rounded, size: 18),
            ),
            ButtonSegment(
              value: MetalType.platinum,
              label: Text(s.platinum),
              icon: const Icon(Icons.diamond_outlined, size: 18),
            ),
          ],
          selected: {_metal},
          onSelectionChanged: (set) {
            setState(() {
              _metal = set.first;
              if (_metal != MetalType.gold) {
                _useCustomFineness = true;
                _customFinenessCtrl.text =
                    _metal == MetalType.silver ? '925' : '950';
              } else {
                _useCustomFineness = false;
                _selectedPreset = KaratPreset.k18;
              }
            });
          },
        ),
        const SizedBox(height: 12),

        // 3. Karat / Fineness Selector
        GoldCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('اختيار العيار / النقاء', 'Select Karat / Fineness'),
                subtitle: s.t(
                  'أعيرة السوق الليبي الأساسية أو عيار/سهم مخصص (مثل 750، 875، 925)',
                  'Libyan standard karats or custom fineness (e.g. 750, 875, 925)',
                ),
                icon: Icons.tune_rounded,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_metal == MetalType.gold)
                    ...KaratPreset.values.map(
                      (k) => ChoiceChip(
                        label: Text(
                          s.isArabic
                              ? 'عيار ${k.karat} (${k.fineness.toStringAsFixed(0)})'
                              : '${k.karat}K (${k.fineness.toStringAsFixed(0)})',
                        ),
                        selected: !_useCustomFineness && _selectedPreset == k,
                        onSelected: (_) => setState(() {
                          _useCustomFineness = false;
                          _selectedPreset = k;
                        }),
                      ),
                    ),
                  if (_metal == MetalType.silver) ...[
                    ChoiceChip(
                      label: Text(s.t('فضة 999 (نقي)', 'Silver 999')),
                      selected:
                          _useCustomFineness && _customFinenessCtrl.text == '999',
                      onSelected: (_) => setState(() {
                        _useCustomFineness = true;
                        _customFinenessCtrl.text = '999';
                      }),
                    ),
                    ChoiceChip(
                      label: Text(s.t('فضة 925 (إيطالي)', 'Sterling 925')),
                      selected:
                          _useCustomFineness && _customFinenessCtrl.text == '925',
                      onSelected: (_) => setState(() {
                        _useCustomFineness = true;
                        _customFinenessCtrl.text = '925';
                      }),
                    ),
                  ],
                  ChoiceChip(
                    label: Text(s.t('عيار / سهم مخصص', 'Custom Purity')),
                    selected: _useCustomFineness,
                    onSelected: (_) => setState(() {
                      _useCustomFineness = true;
                    }),
                  ),
                ],
              ),
              if (_useCustomFineness) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _customFinenessCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: s.t(
                      'أدخل السهم (100–1000 مثل 750) أو العيار (1–24 مثل 18.5)',
                      'Enter fineness (100–1000) or karat (1–24)',
                    ),
                    suffixText: s.t('سهم / K', 'Fine / K'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Hero Global Spot Price + Negotiation Ranges
        GoldCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.spotPrice} — ${s.isArabic ? purity.labelAr : purity.labelEn}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.goldBright,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${AppFormatters.money(quote.spotGramLyd)} ${s.lyd} / ${s.gram}',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: s.t('مشاركة السعر', 'Share price'),
                    onPressed: () {
                      final text =
                          'ميزان الذهب ليبيا\n'
                          '${purity.labelAr} (${_metal.symbol})\n'
                          'الأونصة: \$${AppFormatters.money(quote.ounceUsd)} | الدولار: ${AppFormatters.money(quote.usdLyd)} د.ل\n'
                          'السعر العالمي المسبوك: ${AppFormatters.money(quote.spotGramLyd)} د.ل/غ\n'
                          'حاجة نظيفة: ${AppFormatters.money(quote.cleanPieceGramLyd)} د.ل\n'
                          'بيع ممتاز: ${AppFormatters.money(quote.excellentGramLyd)} د.ل\n'
                          'بيع جيد (متوسط السوق): ${AppFormatters.money(quote.goodGramLyd)} د.ل\n'
                          'الحد الأدنى المقبول: ${AppFormatters.money(quote.minAcceptableGramLyd)} د.ل';
                      c.exporter.sharePlainText(text);
                    },
                    icon: const Icon(Icons.share_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: c.settings.enabledCurrencies.map((cur) {
                  final converted =
                      c.market.convertFromLyd(quote.spotGramLyd, cur);
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${AppFormatters.money(converted)} ${cur.code}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                s.t('نطاقات التفاوض الواقعية عند البيع للمحلات:',
                    'Realistic Dealer Negotiation Ranges:'),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: MetricBadge(
                      label: s.cleanPiece,
                      value: '${AppFormatters.money(quote.cleanPieceGramLyd)} ${s.lyd}',
                      subValue: _spreadSubLabel(
                        c.settings.spreadConfig.unit,
                        c.settings.spreadConfig.cleanPieceDiscount,
                        c.settings.spreadConfig.cleanPieceFixedLyd,
                        s,
                      ),
                      accentColor: AppColors.sky,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricBadge(
                      label: s.excellentSell,
                      value: '${AppFormatters.money(quote.excellentGramLyd)} ${s.lyd}',
                      subValue: _spreadSubLabel(
                        c.settings.spreadConfig.unit,
                        c.settings.spreadConfig.excellentDiscount,
                        c.settings.spreadConfig.excellentFixedLyd,
                        s,
                      ),
                      accentColor: AppColors.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: MetricBadge(
                      label: s.goodSell,
                      value: '${AppFormatters.money(quote.goodGramLyd)} ${s.lyd}',
                      subValue: _spreadSubLabel(
                        c.settings.spreadConfig.unit,
                        c.settings.spreadConfig.goodDiscount,
                        c.settings.spreadConfig.goodFixedLyd,
                        s,
                      ),
                      accentColor: AppColors.goldPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricBadge(
                      label: s.minAcceptable,
                      value:
                          '${AppFormatters.money(quote.minAcceptableGramLyd)} ${s.lyd}',
                      subValue: _spreadSubLabel(
                        c.settings.spreadConfig.unit,
                        c.settings.spreadConfig.minAcceptableDiscount,
                        c.settings.spreadConfig.minAcceptableFixedLyd,
                        s,
                      ),
                      accentColor: AppColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () =>
                    setState(() => _showFormulaDetails = !_showFormulaDetails),
                child: Row(
                  children: [
                    Icon(
                      _showFormulaDetails
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      s.t('خطوات المعادلة المختصرة (طريقة الفيديو)',
                          'Step-by-Step Formula Breakdown'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (_showFormulaDetails) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1) ${s.t('سعر الغرام بالدولار', 'Gram in USD')}:  '
                        '${AppFormatters.money(quote.ounceUsd)} ÷ ${quote.divisor.toStringAsFixed(c.settings.precisionMode == PrecisionMode.videoRounded ? 2 : 4)} '
                        '= \$${AppFormatters.precise(quote.spotGramUsd)}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '2) ${s.t('التحويل للدينار الليبي', 'Convert to LYD')}:  '
                        '\$${AppFormatters.precise(quote.spotGramUsd)} × ${AppFormatters.money(quote.usdLyd)} '
                        '= ${AppFormatters.money(quote.spotGramLyd)} ${s.lyd}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 5. Instant Dealer Offer Evaluator
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('تقييم عرض المحل الفوري', 'Instant Dealer Offer Check'),
                subtitle: s.t(
                  'أدخل السعر الذي عرضه عليك الصائغ للغرام لتعرف هل هو عادل أم منخفض',
                  'Enter the shop offer per gram to check fairness instantly',
                ),
                icon: Icons.gavel_rounded,
              ),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _offerPriceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('عرض المحل (د.ل/غرام)', 'Offer (LYD/g)'),
                        hintText: AppFormatters.money(quote.goodGramLyd),
                        suffixText: s.lyd,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _offerWeightCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('الوزن (غ)', 'Weight (g)'),
                        suffixText: s.gram,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(s.scrapPiece),
                    selected: _offerCondition == PieceCondition.scrap,
                    onSelected: (_) =>
                        setState(() => _offerCondition = PieceCondition.scrap),
                  ),
                  ChoiceChip(
                    label: Text(s.cleanPiece),
                    selected: _offerCondition == PieceCondition.cleanReusable,
                    onSelected: (_) => setState(
                      () => _offerCondition = PieceCondition.cleanReusable,
                    ),
                  ),
                ],
              ),
              if (evaluation != null) ...[
                const SizedBox(height: 12),
                _OfferVerdictBox(evaluation: evaluation, strings: s),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 6. All Karats Summary Table (Gold)
        if (_metal == MetalType.gold)
          GoldCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: s.t('جدول جميع الأعيرة الآن', 'All Karats Live Table'),
                  subtitle: s.t(
                    'المسبوك عالمياً مقابل متوسط بيع الكسر في السوق',
                    'Global spot vs realistic market scrap rate',
                  ),
                  icon: Icons.table_chart_rounded,
                ),
                ...KaratPreset.values.map((k) {
                  final q = c.engine.calculateScrapQuote(
                    ounceUsd: c.market.goldOunceUsd,
                    usdLyd: c.market.activeUsdLyd,
                    purity: PuritySpec.fromPreset(k),
                    precisionMode: c.settings.precisionMode,
                    spreadConfig: c.settings.spreadConfig,
                  );
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor:
                              AppColors.goldPrimary.withValues(alpha: 0.2),
                          child: Text(
                            '${k.karat}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: AppColors.goldBright,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.isArabic
                                    ? 'عيار ${k.karat} (÷ ${q.divisor.toStringAsFixed(2)})'
                                    : '${k.karat}K (÷ ${q.divisor.toStringAsFixed(2)})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '\$${AppFormatters.money(q.spotGramUsd)} / ${s.gram}',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${AppFormatters.money(q.spotGramLyd)} ${s.lyd}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.goldBright,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              '${s.t('كسر', 'Scrap')}: ${AppFormatters.money(q.goodGramLyd)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  String _spreadSubLabel(
    SpreadUnit unit,
    double pct,
    double fixedLyd,
    AppStrings s,
  ) {
    if (unit == SpreadUnit.fixedLydPerGram) {
      return '-${AppFormatters.money(fixedLyd)} ${s.lyd}';
    }
    return '-${pct.toStringAsFixed(1)}%';
  }
}

class _OfferVerdictBox extends StatelessWidget {
  const _OfferVerdictBox({
    required this.evaluation,
    required this.strings,
  });

  final OfferEvaluation evaluation;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final (color, title, icon) = switch (evaluation.verdict) {
      OfferVerdict.aboveSpot => (
        AppColors.sky,
        strings.t('عرض استثنائي (أعلى من السعر العالمي!)', 'Exceptional (Above Spot!)'),
        Icons.verified_rounded,
      ),
      OfferVerdict.excellent => (
        AppColors.emerald,
        strings.t('عرض ممتاز — قريب جداً من المسبوك', 'Excellent Offer — Very Close to Spot'),
        Icons.thumb_up_alt_rounded,
      ),
      OfferVerdict.good => (
        AppColors.goldPrimary,
        strings.t('عرض جيد — ضمن متوسط السوق الليبي', 'Good Offer — Fair Market Range'),
        Icons.check_circle_rounded,
      ),
      OfferVerdict.acceptable => (
        AppColors.amber,
        strings.t('مقبول (عند الحد الأدنى) — حاول التفاوض قليلاً', 'Acceptable (Minimum) — Negotiate Slightly'),
        Icons.info_rounded,
      ),
      OfferVerdict.low => (
        AppColors.crimson,
        strings.t('عرض منخفض — يُنصح بالتفاوض أو مقارنة محل آخر', 'Low Offer — Compare Another Shop'),
        Icons.warning_amber_rounded,
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: color,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${strings.t('الفارق عن المسبوك للغرام', 'Diff vs Spot/g')}: '
            '${evaluation.diffLyd >= 0 ? '+' : ''}${AppFormatters.money(evaluation.diffLyd)} ${strings.lyd} '
            '(${AppFormatters.percent(evaluation.diffPercent, withSign: true)})',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${strings.t('إجمالي العرض لـ', 'Total Offer for')} ${AppFormatters.grams(evaluation.weightGrams)} ${strings.gram}: '
            '${AppFormatters.money(evaluation.totalOfferedLyd)} ${strings.lyd}  '
            '(${strings.t('الفارق الكلي', 'Total Diff')}: ${AppFormatters.money(evaluation.totalDiffLyd)} ${strings.lyd})',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
