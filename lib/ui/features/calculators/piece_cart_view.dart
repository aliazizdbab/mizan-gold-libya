import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/calculation_models.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';

class PieceCartView extends StatefulWidget {
  const PieceCartView({super.key, required this.controller});

  final AppController controller;

  @override
  State<PieceCartView> createState() => _PieceCartViewState();
}

class _PieceCartViewState extends State<PieceCartView> {
  final _titleCtrl = TextEditingController();
  final _grossCtrl = TextEditingController(text: '15.0');
  final _stoneCtrl = TextEditingController(text: '0.5');
  final _solderCtrl = TextEditingController(text: '1.0');
  final _customSpreadCtrl = TextEditingController();

  MetalType _metal = MetalType.gold;
  KaratPreset _karat = KaratPreset.k18;
  PieceCondition _condition = PieceCondition.scrap;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _grossCtrl.dispose();
    _stoneCtrl.dispose();
    _solderCtrl.dispose();
    _customSpreadCtrl.dispose();
    super.dispose();
  }

  PieceItem _buildDraftPiece() {
    final gross = double.tryParse(_grossCtrl.text.replaceAll(',', '.')) ?? 0;
    final stones = double.tryParse(_stoneCtrl.text.replaceAll(',', '.')) ?? 0;
    final solder = double.tryParse(_solderCtrl.text.replaceAll(',', '.')) ?? 0;
    final customSpread =
        double.tryParse(_customSpreadCtrl.text.replaceAll(',', '.'));

    final purity = _metal == MetalType.gold
        ? PuritySpec.fromPreset(_karat)
        : PuritySpec.fromCustomFineness(_metal == MetalType.silver ? 925 : 950);

    return PieceItem(
      id: 'piece_${DateTime.now().microsecondsSinceEpoch}',
      title: _titleCtrl.text.trim().isEmpty
          ? (_condition == PieceCondition.cleanReusable
              ? 'قطعة نظيفة (${purity.labelAr})'
              : 'قطعة كسر (${purity.labelAr})')
          : _titleCtrl.text.trim(),
      metal: _metal,
      purity: purity,
      grossWeightGrams: gross,
      stoneDeductionGrams: stones,
      solderLossPercent: solder,
      condition: _condition,
      customSpreadPercent: customSpread,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;
    final draft = _buildDraftPiece();
    final draftCalc = c.engine.calculateCart(
      items: [draft],
      market: c.market,
      precisionMode: c.settings.precisionMode,
      spreadConfig: c.settings.spreadConfig,
    );
    final pricedDraft = draftCalc.pieces.first;
    final cartSummary = c.cartSummary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('حاسبة القطعة الكاملة (مع الفصوص واللحام)',
                    'Full Piece Calculator (Stones & Solder)'),
                subtitle: s.t(
                  'احسب الوزن الصافي بعد خصم الأحجار ونسبة اللحام وأضفها للسلة',
                  'Deduct stones and solder loss, then add to multi-piece cart',
                ),
                icon: Icons.scale_rounded,
              ),
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: s.t('وصف القطعة (اختياري)', 'Piece Name (Optional)'),
                  hintText: s.t('مثال: أسورة عيار 18 / خاتم بفصوص', 'e.g. 18K Bracelet'),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ...KaratPreset.values.map(
                    (k) => ChoiceChip(
                      label: Text('${k.karat}K'),
                      selected: _metal == MetalType.gold && _karat == k,
                      onSelected: (_) => setState(() {
                        _metal = MetalType.gold;
                        _karat = k;
                      }),
                    ),
                  ),
                  ChoiceChip(
                    label: Text(s.silver),
                    selected: _metal == MetalType.silver,
                    onSelected: (_) => setState(() => _metal = MetalType.silver),
                  ),
                  ChoiceChip(
                    label: Text(s.platinum),
                    selected: _metal == MetalType.platinum,
                    onSelected: (_) => setState(() => _metal = MetalType.platinum),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _grossCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('الوزن الإجمالي (غ)', 'Gross (g)'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _stoneCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('خصم الفصوص (غ)', 'Stones (g)'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _solderCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: s.t('اللحام/الهدر %', 'Solder %'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<PieceCondition>(
                      segments: [
                        ButtonSegment(
                          value: PieceCondition.scrap,
                          label: Text(s.scrapPiece),
                        ),
                        ButtonSegment(
                          value: PieceCondition.cleanReusable,
                          label: Text(s.cleanPiece),
                        ),
                      ],
                      selected: {_condition},
                      onSelectionChanged: (v) =>
                          setState(() => _condition = v.first),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _customSpreadCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: s.t(
                    'نسبة خصم/هامش مخصصة % (اتركه فارغاً لاستخدام الافتراضي)',
                    'Custom spread % (leave blank for default)',
                  ),
                  suffixText: '%',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: MetricBadge(
                      label: s.t('الوزن الصافي', 'Net Weight'),
                      value: '${AppFormatters.grams(pricedDraft.netWeightGrams)} ${s.gram}',
                      subValue:
                          '${s.t('مكافئ 24K', '24K Eq')}: ${AppFormatters.grams(pricedDraft.pure24kEquivalentGrams)} ${s.gram}',
                      accentColor: AppColors.sky,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricBadge(
                      label: s.t('قيمة القطعة الصافية', 'Net Piece Value'),
                      value: '${AppFormatters.money(pricedDraft.netTotalLyd)} ${s.lyd}',
                      subValue:
                          '\$${AppFormatters.money(pricedDraft.netTotalUsd)} (${AppFormatters.money(pricedDraft.appliedGramLyd)}/${s.gram})',
                      accentColor: AppColors.goldPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: draft.grossWeightGrams > 0
                      ? () {
                          c.addPieceToCart(draft);
                          _titleCtrl.clear();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.t(
                                'تمت إضافة القطعة إلى السلة بنجاح',
                                'Piece added to cart',
                              )),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: Text(s.t('إضافة القطعة إلى سلة التسعير', 'Add Piece to Cart')),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Multi-Piece Cart Summary
        GoldCard(
          highlighted: cartSummary.pieces.isNotEmpty,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t(
                  'سلة القطع المتعددة (${cartSummary.pieces.length})',
                  'Multi-Piece Cart (${cartSummary.pieces.length})',
                ),
                subtitle: s.t(
                  'تُستخدم مباشرة في إيصال التاجر PDF ومشاركة عرض السعر',
                  'Directly linked to Merchant PDF Quote/Receipt',
                ),
                icon: Icons.shopping_bag_rounded,
                trailing: cartSummary.pieces.isNotEmpty
                    ? TextButton(
                        onPressed: c.clearCart,
                        child: Text(s.t('تفريغ', 'Clear')),
                      )
                    : null,
              ),
              if (cartSummary.pieces.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      s.t('السلة فارغة — أضف قطعة أو أكثر لحساب الإجمالي دفعة واحدة.',
                          'Cart is empty — add pieces to total them together.'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                )
              else ...[
                ...cartSummary.pieces.map(
                  (p) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      p.item.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      '${s.t('صافي', 'Net')}: ${AppFormatters.grams(p.netWeightGrams)}غ × ${AppFormatters.money(p.appliedGramLyd)} ${s.lyd}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${AppFormatters.money(p.netTotalLyd)} ${s.lyd}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.goldBright,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 19),
                          onPressed: () => c.removePieceFromCart(p.item.id),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${s.t('إجمالي الوزن الصافي', 'Total Net Weight')}: ${AppFormatters.grams(cartSummary.totalNetGrams)} ${s.gram}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    Text(
                      '${AppFormatters.money(cartSummary.totalNetLyd)} ${s.lyd}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldBright,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    '≈ \$${AppFormatters.money(cartSummary.totalNetUsd)} USD  |  ${s.t('مسبوك عالمي', 'Spot')}: ${AppFormatters.money(cartSummary.totalSpotLyd)} ${s.lyd}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => c.exporter.shareCartReceiptPdf(
                          shop: c.shopProfile,
                          cart: cartSummary,
                          market: c.market,
                        ),
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                        label: Text(s.t('مشاركة PDF', 'Share PDF')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final lines = cartSummary.pieces
                              .map(
                                (p) =>
                                    '• ${p.item.title}: ${AppFormatters.grams(p.netWeightGrams)}غ = ${AppFormatters.money(p.netTotalLyd)} د.ل',
                              )
                              .join('\n');
                          c.exporter.sharePlainText(
                            'تقييم سلة الذهب — ميزان الذهب ليبيا\n$lines\n'
                            'الإجمالي الصافي: ${AppFormatters.money(cartSummary.totalNetLyd)} د.ل (\$${AppFormatters.money(cartSummary.totalNetUsd)})',
                          );
                        },
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: Text(s.t('مشاركة ملخص', 'Share Summary')),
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
}
