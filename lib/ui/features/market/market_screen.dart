import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/merchant_models.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';
import '../../core/widgets/tradingview_embed_mobile.dart'
    if (dart.library.js_interop) '../../core/widgets/tradingview_embed_web.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  MetalType _chartMetal = MetalType.gold;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final checkedCount = c.checklist.where((item) => item.isChecked).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // 1. Live TradingView Chart
        GoldCard(
          highlighted: true,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('مخطط TradingView المباشر', 'Live TradingView Chart'),
                subtitle: s.t(
                  'مرجع الأونصة الفوري XAUUSD (أفضل من عقود الفروقات عند تقلب السوق)',
                  'Standard spot reference XAUUSD / XAGUSD / XPTUSD',
                ),
                icon: Icons.candlestick_chart_rounded,
                trailing: IconButton(
                  tooltip: s.t('فتح في TradingView', 'Open in TradingView'),
                  icon: const Icon(Icons.open_in_new_rounded, size: 19),
                  onPressed: () async {
                    final uri = Uri.parse(
                      'https://www.tradingview.com/chart/?symbol=${_chartMetal.tradingViewSymbol}',
                    );
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                ),
              ),
              Wrap(
                spacing: 8,
                children: MetalType.values
                    .map(
                      (m) => ChoiceChip(
                        label: Text(m.symbol),
                        selected: _chartMetal == m,
                        onSelected: (_) => setState(() => _chartMetal = m),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 310,
                  width: double.infinity,
                  child: PlatformTradingViewEmbed(
                    symbol: _chartMetal.tradingViewSymbol,
                    isDark: isDark,
                    isArabic: s.isArabic,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Price Alerts Manager
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('التنبيهات السعرية الذكية (${c.alerts.length})',
                    'Smart Price Alerts (${c.alerts.length})'),
                subtitle: s.t(
                  'فحص فوري عند الفتح + تحديث دوري + إشعار خلفي على أندرويد كل 15–30 دقيقة',
                  'Instant, foreground periodic, and Android background checks',
                ),
                icon: Icons.notifications_active_rounded,
                trailing: ElevatedButton.icon(
                  onPressed: () => _showAddAlertDialog(context, s),
                  icon: const Icon(Icons.add_alert_rounded, size: 17),
                  label: Text(s.t('تنبيه جديد', 'Add')),
                ),
              ),
              if (c.alerts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    s.t(
                      'لا توجد تنبيهات مضافة بعد — أضف هدفاً لسعر غرام عيار 18 أو الأونصة ليصلك إشعار فور وصوله.',
                      'No alerts yet — add a target for 18K gram or XAUUSD.',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                )
              else
                ...c.alerts.map((alert) {
                  final currentVal = c.currentAlertMetricValue(alert.metric);
                  final met = alert.isConditionMet(currentVal);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: (met
                              ? AppColors.emerald
                              : AppColors.goldPrimary)
                          .withValues(alpha: 0.18),
                      child: Icon(
                        met
                            ? Icons.check_circle_rounded
                            : Icons.notifications_outlined,
                        color: met ? AppColors.emerald : AppColors.goldBright,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '${_alertMetricLabel(s, alert.metric)} '
                      '${alert.direction == AlertDirection.aboveOrEqual ? '≥' : '≤'} '
                      '${AppFormatters.money(alert.targetValue)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      '${s.t('الحالي', 'Current')}: ${AppFormatters.money(currentVal)}'
                      '${alert.note.isNotEmpty ? ' • ${alert.note}' : ''}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: alert.isEnabled,
                          onChanged: (v) => c.toggleAlert(alert.id, v),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => c.deleteAlert(alert.id),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Neighboring Currencies Gold Matrix
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('أسعار الغرام بالعملات المجاورة',
                    'Gram Prices in Regional Currencies'),
                subtitle: s.t(
                  'مقارنة سريعة بين الدينار الليبي والدولار واليورو والدينار التونسي والجنيه المصري',
                  'Quick comparison across LYD, USD, EUR, TND, and EGP',
                ),
                icon: Icons.currency_exchange_rounded,
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 18,
                  columns: [
                    DataColumn(label: Text(s.t('العيار', 'Karat'))),
                    DataColumn(label: Text(s.lyd)),
                    const DataColumn(label: Text('USD')),
                    const DataColumn(label: Text('EUR')),
                    const DataColumn(label: Text('TND')),
                    const DataColumn(label: Text('EGP')),
                  ],
                  rows: KaratPreset.values.map((k) {
                    final q = c.engine.calculateScrapQuote(
                      ounceUsd: c.market.goldOunceUsd,
                      usdLyd: c.market.activeUsdLyd,
                      purity: PuritySpec.fromPreset(k),
                      precisionMode: c.settings.precisionMode,
                      spreadConfig: c.settings.spreadConfig,
                    );
                    return DataRow(
                      cells: [
                        DataCell(Text('${k.karat}K',
                            style: const TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text(AppFormatters.money(q.spotGramLyd))),
                        DataCell(Text(AppFormatters.money(
                            c.market.convertFromLyd(q.spotGramLyd, SecondaryCurrency.usd)))),
                        DataCell(Text(AppFormatters.money(
                            c.market.convertFromLyd(q.spotGramLyd, SecondaryCurrency.eur)))),
                        DataCell(Text(AppFormatters.money(
                            c.market.convertFromLyd(q.spotGramLyd, SecondaryCurrency.tnd)))),
                        DataCell(Text(AppFormatters.money(
                            c.market.convertFromLyd(q.spotGramLyd, SecondaryCurrency.egp)))),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Interactive Pre-Sale Checklist (from video analysis)
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('قائمة التحقق التفاعلية قبل البيع والشراء',
                    'Interactive Pre-Sale Checklist'),
                subtitle: s.t(
                  'مكتمل $checkedCount من ${c.checklist.length} — مستخلصة من تحليل الفيديو',
                  'Completed $checkedCount of ${c.checklist.length}',
                ),
                icon: Icons.checklist_rtl_rounded,
                trailing: TextButton(
                  onPressed: c.resetChecklist,
                  child: Text(s.t('إعادة ضبط', 'Reset')),
                ),
              ),
              LinearProgressIndicator(
                value: c.checklist.isEmpty ? 0 : checkedCount / c.checklist.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(height: 8),
              ...c.checklist.map(
                (item) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: item.isChecked,
                  onChanged: (_) => c.toggleChecklistItem(item.id),
                  title: Text(
                    s.isArabic ? item.titleAr : item.titleEn,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      decoration:
                          item.isChecked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text(
                    s.isArabic ? item.detailAr : item.detailEn,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _alertMetricLabel(AppStrings s, AlertMetric m) => switch (m) {
    AlertMetric.goldOunceUsd => s.t('أونصة الذهب (USD)', 'Gold Ounce (USD)'),
    AlertMetric.gram18kLyd => s.t('غرام عيار 18 (د.ل)', '18K Gram (LYD)'),
    AlertMetric.gram21kLyd => s.t('غرام عيار 21 (د.ل)', '21K Gram (LYD)'),
    AlertMetric.gram24kLyd => s.t('غرام عيار 24 (د.ل)', '24K Gram (LYD)'),
    AlertMetric.usdLydParallel => s.t('دولار السوق الموازي', 'Parallel USD/LYD'),
  };

  Future<void> _showAddAlertDialog(BuildContext context, AppStrings s) async {
    AlertMetric metric = AlertMetric.gram18kLyd;
    AlertDirection direction = AlertDirection.aboveOrEqual;
    final targetCtrl = TextEditingController(
      text: widget.controller
          .currentAlertMetricValue(metric)
          .toStringAsFixed(2),
    );
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(s.t('إنشاء تنبيه سعري جديد', 'New Price Alert')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<AlertMetric>(
                  initialValue: metric,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: s.t('المؤشر المستهدف', 'Metric'),
                  ),
                  items: AlertMetric.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(_alertMetricLabel(s, m)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setLocal(() {
                      metric = v;
                      targetCtrl.text = widget.controller
                          .currentAlertMetricValue(v)
                          .toStringAsFixed(2);
                    });
                  },
                ),
                const SizedBox(height: 10),
                SegmentedButton<AlertDirection>(
                  segments: [
                    ButtonSegment(
                      value: AlertDirection.aboveOrEqual,
                      label: Text(s.t('صعود إلى ≥', 'Rises ≥')),
                    ),
                    ButtonSegment(
                      value: AlertDirection.belowOrEqual,
                      label: Text(s.t('هبوط إلى ≤', 'Drops ≤')),
                    ),
                  ],
                  selected: {direction},
                  onSelectionChanged: (v) =>
                      setLocal(() => direction = v.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: targetCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: s.t('السعر المستهدف', 'Target Value'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: s.t('ملاحظة (اختياري)', 'Note (Optional)'),
                  ),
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
                final target =
                    double.tryParse(targetCtrl.text.replaceAll(',', '.'));
                if (target == null || target <= 0) return;
                widget.controller.addAlert(
                  PriceAlert(
                    id: 'alert_${DateTime.now().microsecondsSinceEpoch}',
                    metric: metric,
                    direction: direction,
                    targetValue: target,
                    note: noteCtrl.text.trim(),
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(s.t('حفظ التنبيه', 'Save Alert')),
            ),
          ],
        ),
      ),
    );
  }
}
