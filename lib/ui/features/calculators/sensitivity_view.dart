import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';

class SensitivityView extends StatefulWidget {
  const SensitivityView({super.key, required this.controller});

  final AppController controller;

  @override
  State<SensitivityView> createState() => _SensitivityViewState();
}

class _SensitivityViewState extends State<SensitivityView> {
  KaratPreset _karat = KaratPreset.k18;
  double _ounceDeltaPct = -2.0;
  double _fxDeltaPct = 3.5;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;

    final sim = c.engine.simulateSensitivity(
      baseOunceUsd: c.market.goldOunceUsd,
      baseUsdLyd: c.market.activeUsdLyd,
      purity: PuritySpec.fromPreset(_karat),
      precisionMode: c.settings.precisionMode,
      ounceChangePercent: _ounceDeltaPct,
      fxChangePercent: _fxDeltaPct,
    );

    final isUp = sim.netLocalDiffLyd >= 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        GoldCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('لماذا يرتفع الذهب في ليبيا رغم هبوطه عالمياً؟',
                    'Why Can Gold Rise in Libya When Global Gold Drops?'),
                subtitle: s.t(
                  'جرّب محاكي «ماذا لو» لترى كيف يلغي ارتفاع الدولار الموازي أثر هبوط الأونصة',
                  'Use the What-If simulator to see FX vs Global Ounce interplay',
                ),
                icon: Icons.insights_rounded,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: Text(s.t('أونصة -2% ودولار +3.5%', 'Ounce -2% / FX +3.5%')),
                    onPressed: () => setState(() {
                      _ounceDeltaPct = -2.0;
                      _fxDeltaPct = 3.5;
                    }),
                  ),
                  ActionChip(
                    label: Text(s.t('توازن (-1% و +1%)', 'Offset (-1% / +1%)')),
                    onPressed: () => setState(() {
                      _ounceDeltaPct = -1.0;
                      _fxDeltaPct = 1.0;
                    }),
                  ),
                  ActionChip(
                    label: Text(s.t('صعود مزدوج (+5% و +5%)', 'Double Surge (+5%/+5%)')),
                    onPressed: () => setState(() {
                      _ounceDeltaPct = 5.0;
                      _fxDeltaPct = 5.0;
                    }),
                  ),
                  ActionChip(
                    label: Text(s.t('تصفير', 'Reset')),
                    onPressed: () => setState(() {
                      _ounceDeltaPct = 0;
                      _fxDeltaPct = 0;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [KaratPreset.k24, KaratPreset.k21, KaratPreset.k18]
                    .map(
                      (k) => ChoiceChip(
                        label: Text('${k.karat}K'),
                        selected: _karat == k,
                        onSelected: (_) => setState(() => _karat = k),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.t('تغيّر الأونصة العالمية (XAUUSD)', 'Global Ounce Change'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    AppFormatters.percent(_ounceDeltaPct, withSign: true),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _ounceDeltaPct >= 0
                          ? AppColors.emerald
                          : AppColors.crimson,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _ounceDeltaPct,
                min: -20,
                max: 20,
                divisions: 80,
                onChanged: (v) => setState(() => _ounceDeltaPct = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.t('تغيّر سعر الدولار المحلي (USD/LYD)', 'Local USD/LYD Change'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    AppFormatters.percent(_fxDeltaPct, withSign: true),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _fxDeltaPct >= 0
                          ? AppColors.amber
                          : AppColors.emerald,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _fxDeltaPct,
                min: -20,
                max: 20,
                divisions: 80,
                onChanged: (v) => setState(() => _fxDeltaPct = v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: MetricBadge(
                      label: s.t('السعر الحالي للغرام', 'Current Spot/g'),
                      value: '${AppFormatters.money(sim.baseGramLyd)} ${s.lyd}',
                      accentColor: AppColors.sky,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricBadge(
                      label: s.t('السعر المتوقع بعد التغيّر', 'Simulated Spot/g'),
                      value:
                          '${AppFormatters.money(sim.simulatedGramLyd)} ${s.lyd}',
                      subValue:
                          '${isUp ? '+' : ''}${AppFormatters.money(sim.netLocalDiffLyd)} ${s.lyd} (${AppFormatters.percent(sim.netLocalChangePercent, withSign: true)})',
                      accentColor: isUp ? AppColors.emerald : AppColors.crimson,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Interactive fl_chart BarChart comparing Base / Ounce-only / FX-only / Net
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('مقارنة أثر كل متغير على الغرام (د.ل)',
                    'Impact Breakdown per Gram (LYD)'),
                icon: Icons.bar_chart_rounded,
              ),
              SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: true, drawVerticalLine: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 48,
                          getTitlesWidget: (val, _) => Text(
                            val.toStringAsFixed(0),
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, _) {
                            final labels = [
                              s.t('الحالي', 'Base'),
                              s.t('الأونصة فقط', 'Ounce'),
                              s.t('الدولار فقط', 'FX Only'),
                              s.t('المحصلة', 'Net'),
                            ];
                            final i = val.toInt();
                            if (i < 0 || i >= labels.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                labels[i],
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      _bar(0, sim.baseGramLyd, AppColors.sky),
                      _bar(1, sim.ounceOnlyGramLyd, AppColors.goldPrimary),
                      _bar(2, sim.fxOnlyGramLyd, AppColors.amber),
                      _bar(
                        3,
                        sim.simulatedGramLyd,
                        isUp ? AppColors.emerald : AppColors.crimson,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  BarChartGroupData _bar(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y.clamp(0.0, double.infinity),
          color: color,
          width: 26,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ],
    );
  }
}
