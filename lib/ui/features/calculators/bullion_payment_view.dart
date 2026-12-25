import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/calculation_models.dart';
import '../../../domain/models/metal_models.dart';
import '../../../domain/use_cases/gold_pricing_engine.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';

class BullionPaymentView extends StatefulWidget {
  const BullionPaymentView({super.key, required this.controller});

  final AppController controller;

  @override
  State<BullionPaymentView> createState() => _BullionPaymentViewState();
}

class _BullionPaymentViewState extends State<BullionPaymentView> {
  BullionProduct _selected = GoldPricingEngine.standardBullionCatalog.first;
  final _qtyCtrl = TextEditingController(text: '1');
  final _premiumCtrl = TextEditingController(text: '1.5');

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _premiumCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;
    final qty = (int.tryParse(_qtyCtrl.text) ?? 1).clamp(1, 1000);
    final premium =
        double.tryParse(_premiumCtrl.text.replaceAll(',', '.')) ?? 0;

    final comparison = c.engine.comparePaymentModes(
      weightGrams: _selected.weightGrams * qty,
      purity: PuritySpec.fromPreset(_selected.karat),
      premiumPercent: premium,
      market: c.market,
      precisionMode: c.settings.precisionMode,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        GoldCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('حاسبة السبائك والليرات + كاش مقابل صك',
                    'Bullion & Coins + Cash vs Check'),
                subtitle: s.t(
                  'اختر السبيكة أو الجنيه الذهبي وقارن التكلفة بين الكاش والصك والرسمي',
                  'Pick any standard gold bar or coin and compare Cash vs Check/Transfer',
                ),
                icon: Icons.monetization_on_rounded,
              ),
              DropdownButtonFormField<BullionProduct>(
                initialValue: _selected,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: s.t('نوع السبيكة / الليرة', 'Bullion / Coin Type'),
                ),
                items: GoldPricingEngine.standardBullionCatalog
                    .map(
                      (b) => DropdownMenuItem(
                        value: b,
                        child: Text(
                          s.isArabic ? b.nameAr : b.nameEn,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() {
                    _selected = val;
                    _premiumCtrl.text = val.defaultPremiumPercent.toString();
                  });
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('العدد / الكمية', 'Quantity'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _premiumCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('علاوة السك/المصنعية %', 'Mint Premium %'),
                        suffixText: '%',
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
                      label:
                          '${s.parallelCash} (${AppFormatters.money(c.market.parallelCashUsdLyd)})',
                      value: '${AppFormatters.money(comparison.cashTotalLyd)} ${s.lyd}',
                      accentColor: AppColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricBadge(
                      label:
                          '${s.checkTransfer} (${AppFormatters.money(c.market.checkTransferUsdLyd)})',
                      value:
                          '${AppFormatters.money(comparison.checkTotalLyd)} ${s.lyd}',
                      subValue:
                          '+${AppFormatters.money(comparison.checkExtraLyd)} ${s.lyd} (${AppFormatters.percent(comparison.checkExtraPercent, withSign: true)})',
                      accentColor: AppColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.t('التقييم بالسعر الرسمي', 'Official Rate Reference')} (${AppFormatters.money(c.market.officialUsdLyd)}): '
                      '${AppFormatters.money(comparison.officialTotalLyd)} ${s.lyd}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.t('فرق الكاش مقابل الصك', 'Check vs Cash Extra Cost')}: '
                      '${AppFormatters.money(comparison.checkExtraLyd)} ${s.lyd}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldBright,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('دليل أسعار جميع السبائك والليرات الآن',
                    'Live Bullion & Coin Quick Board'),
                icon: Icons.grid_view_rounded,
              ),
              ...GoldPricingEngine.standardBullionCatalog.map((item) {
                final comp = c.engine.comparePaymentModes(
                  weightGrams: item.weightGrams,
                  purity: PuritySpec.fromPreset(item.karat),
                  premiumPercent: item.defaultPremiumPercent,
                  market: c.market,
                  precisionMode: c.settings.precisionMode,
                );
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    s.isArabic ? item.nameAr : item.nameEn,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  subtitle: Text(
                    '${s.t('صك', 'Check')}: ${AppFormatters.money(comp.checkTotalLyd)} ${s.lyd}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: Text(
                    '${AppFormatters.money(comp.cashTotalLyd)} ${s.lyd}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldBright,
                    ),
                  ),
                  onTap: () => setState(() {
                    _selected = item;
                    _premiumCtrl.text = item.defaultPremiumPercent.toString();
                  }),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
