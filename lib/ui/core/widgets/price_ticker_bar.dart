import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/metal_models.dart';
import '../app_controller.dart';
import 'gold_card.dart';

class PriceTickerBar extends StatelessWidget {
  const PriceTickerBar({
    super.key,
    required this.controller,
    this.activeMetal = MetalType.gold,
  });

  final AppController controller;
  final MetalType activeMetal;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final market = controller.market;
    final theme = Theme.of(context);

    return GoldCard(
      highlighted: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      market.isOfflineFallback
                          ? Icons.cloud_off_rounded
                          : Icons.bolt_rounded,
                      size: 16,
                      color: market.isOfflineFallback
                          ? AppColors.amber
                          : AppColors.emerald,
                    ),
                    Text(
                      market.sourceLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '• ${AppFormatters.timeShort(market.lastUpdated)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              if (market.isManualOunceOverride)
                TextButton.icon(
                  onPressed: controller.clearManualOunceOverride,
                  icon: const Icon(Icons.restore, size: 15),
                  label: Text(
                    s.t('عودة للمباشر', 'Live'),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              IconButton(
                tooltip: s.t('تحديث الأسعار الحية', 'Refresh live prices'),
                onPressed: controller.isRefreshingMarket
                    ? null
                    : () => controller.refreshMarketPrices(),
                icon: controller.isRefreshingMarket
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showEditOunceDialog(context, s),
                  child: MetricBadge(
                    label:
                        '${s.t('أونصة', 'Ounce')} (${activeMetal.symbol}) ✎',
                    value:
                        '\$${AppFormatters.money(market.ounceUsdFor(activeMetal))}',
                    subValue: s.t('اضغط للتعديل اليدوي', 'Tap to override'),
                    accentColor: AppColors.goldPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showEditFxDialog(context, s),
                  child: MetricBadge(
                    label: '${s.t('الدولار', 'USD/LYD')} (${_fxLabel(s, market.activeFxMode)}) ✎',
                    value:
                        '${AppFormatters.money(market.activeUsdLyd)} ${s.lyd}',
                    subValue:
                        '${s.t('الرسمي', 'Official')}: ${AppFormatters.money(market.officialUsdLyd)}',
                    accentColor: AppColors.emerald,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FxModeChip(
                  label:
                      '${s.parallelCash} (${AppFormatters.money(market.parallelCashUsdLyd)})',
                  selected: market.activeFxMode == FxRateMode.parallelCash,
                  onTap: () => controller.setFxMode(FxRateMode.parallelCash),
                ),
                const SizedBox(width: 8),
                _FxModeChip(
                  label:
                      '${s.checkTransfer} (${AppFormatters.money(market.checkTransferUsdLyd)})',
                  selected: market.activeFxMode == FxRateMode.checkTransfer,
                  onTap: () => controller.setFxMode(FxRateMode.checkTransfer),
                ),
                const SizedBox(width: 8),
                _FxModeChip(
                  label:
                      '${s.officialRate} (${AppFormatters.money(market.officialUsdLyd)})',
                  selected: market.activeFxMode == FxRateMode.official,
                  onTap: () => controller.setFxMode(FxRateMode.official),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fxLabel(AppStrings s, FxRateMode mode) => switch (mode) {
    FxRateMode.parallelCash => s.parallelCash,
    FxRateMode.checkTransfer => s.checkTransfer,
    FxRateMode.official => s.officialRate,
  };

  Future<void> _showEditOunceDialog(BuildContext context, AppStrings s) async {
    final textCtrl = TextEditingController(
      text: controller.market.ounceUsdFor(activeMetal).toStringAsFixed(2),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          s.t('تعديل سعر الأونصة (${activeMetal.symbol})',
              'Edit Ounce Price (${activeMetal.symbol})'),
        ),
        content: TextField(
          controller: textCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: s.t('السعر بالدولار الأمريكي (USD)', 'Price in USD'),
            prefixText: '\$ ',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.t('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(textCtrl.text.replaceAll(',', '.'));
              if (val != null && val > 0) {
                controller.updateManualOunce(activeMetal, val);
                Navigator.pop(ctx);
              }
            },
            child: Text(s.t('اعتماد السعر', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditFxDialog(BuildContext context, AppStrings s) async {
    final m = controller.market;
    final cashCtrl =
        TextEditingController(text: m.parallelCashUsdLyd.toStringAsFixed(2));
    final checkCtrl =
        TextEditingController(text: m.checkTransferUsdLyd.toStringAsFixed(2));
    final offCtrl =
        TextEditingController(text: m.officialUsdLyd.toStringAsFixed(2));

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('تحديث أسعار صرف الدولار (د.ل)', 'Update USD/LYD Rates')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: cashCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: s.t('سعر السوق الموازي (كاش)', 'Parallel Cash Rate'),
                  suffixText: s.lyd,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: checkCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: s.t('سعر الصك / الحوالة', 'Check / Transfer Rate'),
                  suffixText: s.lyd,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: offCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: s.t('السعر الرسمي (المصرف المركزي)', 'Official Rate'),
                  suffixText: s.lyd,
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
            onPressed: () async {
              final cash = double.tryParse(cashCtrl.text.replaceAll(',', '.'));
              final check = double.tryParse(checkCtrl.text.replaceAll(',', '.'));
              final off = double.tryParse(offCtrl.text.replaceAll(',', '.'));
              final active = m.activeFxMode;
              if (cash != null && cash > 0) {
                await controller.updateFxRate(
                  mode: FxRateMode.parallelCash,
                  value: cash,
                );
              }
              if (check != null && check > 0) {
                await controller.updateFxRate(
                  mode: FxRateMode.checkTransfer,
                  value: check,
                );
              }
              if (off != null && off > 0) {
                await controller.updateFxRate(
                  mode: FxRateMode.official,
                  value: off,
                );
              }
              await controller.setFxMode(active);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.t('حفظ الأسعار', 'Save Rates')),
          ),
        ],
      ),
    );
  }
}

class _FxModeChip extends StatelessWidget {
  const _FxModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 11.5)),
      selected: selected,
      onSelected: (_) => onTap(),
      visualDensity: VisualDensity.compact,
    );
  }
}
