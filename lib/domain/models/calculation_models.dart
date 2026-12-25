import 'metal_models.dart';

class ScrapQuote {
  const ScrapQuote({
    required this.metal,
    required this.purity,
    required this.divisor,
    required this.ounceUsd,
    required this.usdLyd,
    required this.spotGramUsd,
    required this.spotGramLyd,
    required this.cleanPieceGramLyd,
    required this.excellentGramLyd,
    required this.goodGramLyd,
    required this.minAcceptableGramLyd,
  });

  final MetalType metal;
  final PuritySpec purity;
  final double divisor;
  final double ounceUsd;
  final double usdLyd;
  final double spotGramUsd;
  final double spotGramLyd;
  final double cleanPieceGramLyd;
  final double excellentGramLyd;
  final double goodGramLyd;
  final double minAcceptableGramLyd;
}

enum OfferVerdict {
  aboveSpot,
  excellent,
  good,
  acceptable,
  low,
}

class OfferEvaluation {
  const OfferEvaluation({
    required this.spotGramLyd,
    required this.offeredGramLyd,
    required this.diffLyd,
    required this.diffPercent,
    required this.verdict,
    required this.weightGrams,
    required this.totalOfferedLyd,
    required this.totalSpotLyd,
    required this.totalDiffLyd,
  });

  final double spotGramLyd;
  final double offeredGramLyd;
  final double diffLyd;
  final double diffPercent;
  final OfferVerdict verdict;
  final double weightGrams;
  final double totalOfferedLyd;
  final double totalSpotLyd;
  final double totalDiffLyd;
}

class PieceItem {
  const PieceItem({
    required this.id,
    required this.title,
    required this.metal,
    required this.purity,
    required this.grossWeightGrams,
    this.stoneDeductionGrams = 0.0,
    this.solderLossPercent = 0.0,
    this.condition = PieceCondition.scrap,
    this.customSpreadPercent,
    this.customFixedLydPerGram,
  });

  final String id;
  final String title;
  final MetalType metal;
  final PuritySpec purity;
  final double grossWeightGrams;
  final double stoneDeductionGrams;
  final double solderLossPercent;
  final PieceCondition condition;
  final double? customSpreadPercent;
  final double? customFixedLydPerGram;

  double get weightAfterStones =>
      (grossWeightGrams - stoneDeductionGrams).clamp(0.0, double.infinity);

  double get netGoldWeightGrams =>
      weightAfterStones * (1.0 - (solderLossPercent.clamp(0.0, 50.0) / 100.0));

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'metal': metal.name,
    'purity': purity.toJson(),
    'grossWeightGrams': grossWeightGrams,
    'stoneDeductionGrams': stoneDeductionGrams,
    'solderLossPercent': solderLossPercent,
    'condition': condition.name,
    'customSpreadPercent': customSpreadPercent,
    'customFixedLydPerGram': customFixedLydPerGram,
  };

  factory PieceItem.fromJson(Map<String, dynamic> json) {
    return PieceItem(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      metal: MetalType.values.firstWhere(
        (e) => e.name == json['metal'],
        orElse: () => MetalType.gold,
      ),
      purity: PuritySpec.fromJson(
        (json['purity'] as Map<String, dynamic>?) ?? const {},
      ),
      grossWeightGrams: ((json['grossWeightGrams'] as num?) ?? 0).toDouble(),
      stoneDeductionGrams:
          ((json['stoneDeductionGrams'] as num?) ?? 0).toDouble(),
      solderLossPercent: ((json['solderLossPercent'] as num?) ?? 0).toDouble(),
      condition: PieceCondition.values.firstWhere(
        (e) => e.name == json['condition'],
        orElse: () => PieceCondition.scrap,
      ),
      customSpreadPercent: (json['customSpreadPercent'] as num?)?.toDouble(),
      customFixedLydPerGram:
          (json['customFixedLydPerGram'] as num?)?.toDouble(),
    );
  }
}

class PricedPiece {
  const PricedPiece({
    required this.item,
    required this.spotGramLyd,
    required this.appliedGramLyd,
    required this.netWeightGrams,
    required this.pure24kEquivalentGrams,
    required this.spotTotalLyd,
    required this.netTotalLyd,
    required this.netTotalUsd,
  });

  final PieceItem item;
  final double spotGramLyd;
  final double appliedGramLyd;
  final double netWeightGrams;
  final double pure24kEquivalentGrams;
  final double spotTotalLyd;
  final double netTotalLyd;
  final double netTotalUsd;
}

class CartSummary {
  const CartSummary({
    required this.pieces,
    required this.totalGrossGrams,
    required this.totalStoneDeductionGrams,
    required this.totalNetGrams,
    required this.totalPure24kGrams,
    required this.totalSpotLyd,
    required this.totalNetLyd,
    required this.totalNetUsd,
  });

  final List<PricedPiece> pieces;
  final double totalGrossGrams;
  final double totalStoneDeductionGrams;
  final double totalNetGrams;
  final double totalPure24kGrams;
  final double totalSpotLyd;
  final double totalNetLyd;
  final double totalNetUsd;
}

enum CraftsmanshipMode {
  fixedLydPerGram,
  percentageOfGold,
  totalFixedLyd,
}

class PurchaseCalculation {
  const PurchaseCalculation({
    required this.weightGrams,
    required this.spotGramLyd,
    required this.baseGoldTotalLyd,
    required this.craftsmanshipTotalLyd,
    required this.craftsmanshipPerGramLyd,
    required this.storeMarginTotalLyd,
    required this.grandTotalLyd,
    required this.effectiveGramLyd,
    required this.grandTotalUsd,
    required this.markupOverSpotPercent,
  });

  final double weightGrams;
  final double spotGramLyd;
  final double baseGoldTotalLyd;
  final double craftsmanshipTotalLyd;
  final double craftsmanshipPerGramLyd;
  final double storeMarginTotalLyd;
  final double grandTotalLyd;
  final double effectiveGramLyd;
  final double grandTotalUsd;
  final double markupOverSpotPercent;
}

class ShopComparisonEntry {
  const ShopComparisonEntry({
    required this.shopName,
    required this.weightGrams,
    required this.offeredTotalLyd,
    required this.effectiveGramLyd,
    required this.craftsmanshipPerGramLyd,
    required this.markupPercent,
  });

  final String shopName;
  final double weightGrams;
  final double offeredTotalLyd;
  final double effectiveGramLyd;
  final double craftsmanshipPerGramLyd;
  final double markupPercent;
}

class SensitivityAnalysisResult {
  const SensitivityAnalysisResult({
    required this.baseGramLyd,
    required this.simulatedGramLyd,
    required this.ounceChangePercent,
    required this.fxChangePercent,
    required this.netLocalChangePercent,
    required this.netLocalDiffLyd,
    required this.ounceOnlyGramLyd,
    required this.fxOnlyGramLyd,
  });

  final double baseGramLyd;
  final double simulatedGramLyd;
  final double ounceChangePercent;
  final double fxChangePercent;
  final double netLocalChangePercent;
  final double netLocalDiffLyd;
  final double ounceOnlyGramLyd;
  final double fxOnlyGramLyd;
}

class BullionProduct {
  const BullionProduct({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.weightGrams,
    required this.karat,
    required this.defaultPremiumPercent,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final double weightGrams;
  final KaratPreset karat;
  final double defaultPremiumPercent;
}

class PaymentModeComparison {
  const PaymentModeComparison({
    required this.cashTotalLyd,
    required this.checkTotalLyd,
    required this.officialTotalLyd,
    required this.checkExtraLyd,
    required this.checkExtraPercent,
    required this.parallelVsOfficialDiffLyd,
  });

  final double cashTotalLyd;
  final double checkTotalLyd;
  final double officialTotalLyd;
  final double checkExtraLyd;
  final double checkExtraPercent;
  final double parallelVsOfficialDiffLyd;
}

class ZakatCalculationResult {
  const ZakatCalculationResult({
    required this.nisab24kGrams,
    required this.totalPure24kGrams,
    required this.isZakatDue,
    required this.shortfall24kGrams,
    required this.zakatPure24kGrams,
    required this.totalValueLyd,
    required this.zakatDueLyd,
    required this.zakatDueUsd,
    required this.nisabByKarat,
  });

  final double nisab24kGrams;
  final double totalPure24kGrams;
  final bool isZakatDue;
  final double shortfall24kGrams;
  final double zakatPure24kGrams;
  final double totalValueLyd;
  final double zakatDueLyd;
  final double zakatDueUsd;
  final Map<KaratPreset, double> nisabByKarat;
}
