import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';

class ZakatView extends StatefulWidget {
  const ZakatView({super.key, required this.controller});

  final AppController controller;

  @override
  State<ZakatView> createState() => _ZakatViewState();
}

class _ZakatViewState extends State<ZakatView> {
  final Map<KaratPreset, TextEditingController> _controllers = {
    for (final k in KaratPreset.values)
      k: TextEditingController(text: k == KaratPreset.k18 ? '120' : '0'),
  };

  @override
  void dispose() {
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;

    final holdings = <KaratPreset, double>{
      for (final entry in _controllers.entries)
        entry.key:
            double.tryParse(entry.value.text.replaceAll(',', '.')) ?? 0.0,
    };

    final zakat = c.engine.calculateZakat(
      holdingsByKaratGrams: holdings,
      ounceUsd: c.market.goldOunceUsd,
      usdLyd: c.market.activeUsdLyd,
      precisionMode: c.settings.precisionMode,
    );

    final progress = (zakat.totalPure24kGrams / zakat.nisab24kGrams).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        GoldCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('حاسبة زكاة الذهب (النصاب 85غ صافي)',
                    'Gold Zakat Calculator (85g 24K Nisab)'),
                subtitle: s.t(
                  'أدخل أوزان الذهب التي حال عليها الحول بمختلف الأعيرة',
                  'Enter gold weights held for a lunar year across all karats',
                ),
                icon: Icons.volunteer_activism_rounded,
              ),
              ...KaratPreset.values.map(
                (k) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: _controllers[k],
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: s.isArabic
                          ? 'وزن عيار ${k.karat} (النصاب المكافئ: ${zakat.nisabByKarat[k]!.toStringAsFixed(1)} غ)'
                          : '${k.karat}K Weight (Nisab eq: ${zakat.nisabByKarat[k]!.toStringAsFixed(1)} g)',
                      suffixText: s.gram,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                color: zakat.isZakatDue ? AppColors.emerald : AppColors.amber,
              ),
              const SizedBox(height: 8),
              Text(
                '${s.t('مجموع الذهب الخالص (مكافئ عيار 24)', 'Total Pure 24K Equivalent')}: '
                '${AppFormatters.grams(zakat.totalPure24kGrams)} ${s.gram} / 85.00 ${s.gram}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 12),
              if (zakat.isZakatDue)
                Row(
                  children: [
                    Expanded(
                      child: MetricBadge(
                        label: s.t('الزكاة الواجبة (2.5%) بالدينار', 'Zakat Due (2.5%)'),
                        value: '${AppFormatters.money(zakat.zakatDueLyd)} ${s.lyd}',
                        subValue: '\$${AppFormatters.money(zakat.zakatDueUsd)} USD',
                        accentColor: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MetricBadge(
                        label: s.t('مقدار الزكاة بالذهب (24K)', 'Zakat in Pure Gold'),
                        value:
                            '${AppFormatters.grams(zakat.zakatPure24kGrams)} ${s.gram}',
                        subValue:
                            '${s.t('إجمالي القيمة', 'Total Value')}: ${AppFormatters.money(zakat.totalValueLyd)} ${s.lyd}',
                        accentColor: AppColors.goldPrimary,
                      ),
                    ),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    s.t(
                      'لم يبلغ الذهب النصاب بعد — يتبقى ${AppFormatters.grams(zakat.shortfall24kGrams)} غرام من الذهب الخالص (عيار 24) لبلوغ النصاب.',
                      'Below Nisab — ${AppFormatters.grams(zakat.shortfall24kGrams)}g of pure 24K gold remaining.',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.amber,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
