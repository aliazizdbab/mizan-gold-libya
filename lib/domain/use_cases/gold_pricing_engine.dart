import '../models/calculation_models.dart';
import '../models/market_snapshot.dart';
import '../models/metal_models.dart';

/// Pure, side-effect-free pricing engine implementing all formulas from the
/// Libyan Gold Scrap Pricing Analysis as well as extended consumer & merchant tools.
class GoldPricingEngine {
  const GoldPricingEngine();

  static const double zakatNisab24kGrams = 85.0;
  static const double zakatRate = 0.025; // 2.5%

  static const List<BullionProduct> standardBullionCatalog = [
    BullionProduct(
      id: 'ounce_24k',
      nameAr: 'أونصة ذهب سويسرية (31.10غ)',
      nameEn: '1 Troy Ounce 24K Bar (31.10g)',
      weightGrams: KaratPreset.exactTroyOunceGrams,
      karat: KaratPreset.k24,
      defaultPremiumPercent: 1.5,
    ),
    BullionProduct(
      id: 'bar_100g',
      nameAr: 'سبيكة ذهب 100 غرام (عيار 24)',
      nameEn: '100g 24K Gold Bar',
      weightGrams: 100.0,
      karat: KaratPreset.k24,
      defaultPremiumPercent: 1.0,
    ),
    BullionProduct(
      id: 'bar_50g',
      nameAr: 'سبيكة ذهب 50 غرام (عيار 24)',
      nameEn: '50g 24K Gold Bar',
      weightGrams: 50.0,
      karat: KaratPreset.k24,
      defaultPremiumPercent: 1.25,
    ),
    BullionProduct(
      id: 'bar_20g',
      nameAr: 'سبيكة ذهب 20 غرام (عيار 24)',
      nameEn: '20g 24K Gold Bar',
      weightGrams: 20.0,
      karat: KaratPreset.k24,
      defaultPremiumPercent: 1.8,
    ),
    BullionProduct(
      id: 'bar_10g',
      nameAr: 'سبيكة ذهب 10 غرام (عيار 24)',
      nameEn: '10g 24K Gold Bar',
      weightGrams: 10.0,
      karat: KaratPreset.k24,
      defaultPremiumPercent: 2.2,
    ),
    BullionProduct(
      id: 'bar_5g',
      nameAr: 'سبيكة ذهب 5 غرام (عيار 24)',
      nameEn: '5g 24K Gold Bar',
      weightGrams: 5.0,
      karat: KaratPreset.k24,
      defaultPremiumPercent: 2.8,
    ),
    BullionProduct(
      id: 'sovereign_pound',
      nameAr: 'جنيه ذهب إنجليزي / ليرة (8غ عيار 21)',
      nameEn: 'Gold Pound / Sovereign (8g 21K)',
      weightGrams: 8.0,
      karat: KaratPreset.k21,
      defaultPremiumPercent: 2.0,
    ),
    BullionProduct(
      id: 'rashadi_lira',
      nameAr: 'ليرة رشادية (7.2غ عيار 21)',
      nameEn: 'Rashadi Gold Lira (7.2g 21K)',
      weightGrams: 7.2,
      karat: KaratPreset.k21,
      defaultPremiumPercent: 2.5,
    ),
  ];

  /// Computes global spot gram price and realistic Libyan negotiation ranges.
  ScrapQuote calculateScrapQuote({
    required double ounceUsd,
    required double usdLyd,
    required PuritySpec purity,
    required PrecisionMode precisionMode,
    required SpreadConfig spreadConfig,
    MetalType metal = MetalType.gold,
  }) {
    final safeOunce = ounceUsd < 0 ? 0.0 : ounceUsd;
    final safeFx = usdLyd < 0 ? 0.0 : usdLyd;
    final divisor = purity.divisor(precisionMode);
    final spotGramUsd = divisor > 0 ? safeOunce / divisor : 0.0;
    final spotGramLyd = spotGramUsd * safeFx;

    double applyDiscount(double percent, double fixedLyd) {
      if (spreadConfig.unit == SpreadUnit.fixedLydPerGram) {
        return (spotGramLyd - fixedLyd).clamp(0.0, double.infinity);
      }
      return (spotGramLyd * (1.0 - percent / 100.0)).clamp(0.0, double.infinity);
    }

    return ScrapQuote(
      metal: metal,
      purity: purity,
      divisor: divisor,
      ounceUsd: safeOunce,
      usdLyd: safeFx,
      spotGramUsd: spotGramUsd,
      spotGramLyd: spotGramLyd,
      cleanPieceGramLyd: applyDiscount(
        spreadConfig.cleanPieceDiscount,
        spreadConfig.cleanPieceFixedLyd,
      ),
      excellentGramLyd: applyDiscount(
        spreadConfig.excellentDiscount,
        spreadConfig.excellentFixedLyd,
      ),
      goodGramLyd: applyDiscount(
        spreadConfig.goodDiscount,
        spreadConfig.goodFixedLyd,
      ),
      minAcceptableGramLyd: applyDiscount(
        spreadConfig.minAcceptableDiscount,
        spreadConfig.minAcceptableFixedLyd,
      ),
    );
  }

  /// Evaluates a jeweler's offered scrap buyback price per gram against global spot.
  OfferEvaluation evaluateMerchantOffer({
    required double spotGramLyd,
    required double offeredGramLyd,
    required SpreadConfig spreadConfig,
    double weightGrams = 1.0,
    PieceCondition condition = PieceCondition.scrap,
  }) {
    final safeWeight = weightGrams <= 0 ? 1.0 : weightGrams;
    final diffLyd = offeredGramLyd - spotGramLyd;
    final diffPercent = spotGramLyd > 0 ? (diffLyd / spotGramLyd) * 100.0 : 0.0;
    final discountLyd = (spotGramLyd - offeredGramLyd).clamp(0.0, double.infinity);
    final discountPercent =
        spotGramLyd > 0 ? (discountLyd / spotGramLyd) * 100.0 : 0.0;

    final OfferVerdict verdict;
    if (offeredGramLyd >= spotGramLyd) {
      verdict = OfferVerdict.aboveSpot;
    } else if (spreadConfig.unit == SpreadUnit.fixedLydPerGram) {
      final exc = condition == PieceCondition.cleanReusable
          ? spreadConfig.cleanPieceFixedLyd
          : spreadConfig.excellentFixedLyd;
      if (discountLyd <= exc + 1e-6) {
        verdict = OfferVerdict.excellent;
      } else if (discountLyd <= spreadConfig.goodFixedLyd + 1e-6) {
        verdict = OfferVerdict.good;
      } else if (discountLyd <= spreadConfig.minAcceptableFixedLyd + 1e-6) {
        verdict = OfferVerdict.acceptable;
      } else {
        verdict = OfferVerdict.low;
      }
    } else {
      final exc = condition == PieceCondition.cleanReusable
          ? spreadConfig.cleanPieceDiscount
          : spreadConfig.excellentDiscount;
      if (discountPercent <= exc + 1e-6) {
        verdict = OfferVerdict.excellent;
      } else if (discountPercent <= spreadConfig.goodDiscount + 1e-6) {
        verdict = OfferVerdict.good;
      } else if (discountPercent <= spreadConfig.minAcceptableDiscount + 1e-6) {
        verdict = OfferVerdict.acceptable;
      } else {
        verdict = OfferVerdict.low;
      }
    }

    return OfferEvaluation(
      spotGramLyd: spotGramLyd,
      offeredGramLyd: offeredGramLyd,
      diffLyd: diffLyd,
      diffPercent: diffPercent,
      verdict: verdict,
      weightGrams: safeWeight,
      totalOfferedLyd: offeredGramLyd * safeWeight,
      totalSpotLyd: spotGramLyd * safeWeight,
      totalDiffLyd: diffLyd * safeWeight,
    );
  }

  /// Calculates a full piece or multi-piece cart accounting for stone deduction,
  /// solder/refining loss %, and piece condition (scrap vs clean reusable).
  CartSummary calculateCart({
    required List<PieceItem> items,
    required MarketSnapshot market,
    required PrecisionMode precisionMode,
    required SpreadConfig spreadConfig,
  }) {
    final priced = <PricedPiece>[];
    double totalGross = 0;
    double totalStones = 0;
    double totalNet = 0;
    double totalPure24k = 0;
    double totalSpotLyd = 0;
    double totalNetLyd = 0;

    for (final item in items) {
      final quote = calculateScrapQuote(
        ounceUsd: market.ounceUsdFor(item.metal),
        usdLyd: market.activeUsdLyd,
        purity: item.purity,
        precisionMode: precisionMode,
        spreadConfig: spreadConfig,
        metal: item.metal,
      );

      double appliedGramLyd;
      if (item.customFixedLydPerGram != null) {
        appliedGramLyd = (quote.spotGramLyd - item.customFixedLydPerGram!)
            .clamp(0.0, double.infinity);
      } else if (item.customSpreadPercent != null) {
        appliedGramLyd =
            (quote.spotGramLyd * (1.0 - item.customSpreadPercent! / 100.0))
                .clamp(0.0, double.infinity);
      } else {
        appliedGramLyd = item.condition == PieceCondition.cleanReusable
            ? quote.cleanPieceGramLyd
            : quote.goodGramLyd;
      }

      final netWeight = item.netGoldWeightGrams;
      final pure24k = item.metal == MetalType.gold
          ? netWeight * item.purity.purityRatio
          : 0.0;
      final spotTotal = quote.spotGramLyd * netWeight;
      final netTotal = appliedGramLyd * netWeight;
      final netUsd = market.activeUsdLyd > 0 ? netTotal / market.activeUsdLyd : 0.0;

      priced.add(
        PricedPiece(
          item: item,
          spotGramLyd: quote.spotGramLyd,
          appliedGramLyd: appliedGramLyd,
          netWeightGrams: netWeight,
          pure24kEquivalentGrams: pure24k,
          spotTotalLyd: spotTotal,
          netTotalLyd: netTotal,
          netTotalUsd: netUsd,
        ),
      );

      totalGross += item.grossWeightGrams;
      totalStones += item.stoneDeductionGrams;
      totalNet += netWeight;
      totalPure24k += pure24k;
      totalSpotLyd += spotTotal;
      totalNetLyd += netTotal;
    }

    return CartSummary(
      pieces: priced,
      totalGrossGrams: totalGross,
      totalStoneDeductionGrams: totalStones,
      totalNetGrams: totalNet,
      totalPure24kGrams: totalPure24k,
      totalSpotLyd: totalSpotLyd,
      totalNetLyd: totalNetLyd,
      totalNetUsd:
          market.activeUsdLyd > 0 ? totalNetLyd / market.activeUsdLyd : 0.0,
    );
  }

  /// Calculates buying new or used jewelry (craftsmanship fee + store margin).
  PurchaseCalculation calculatePurchase({
    required double spotGramLyd,
    required double usdLyd,
    required double weightGrams,
    required CraftsmanshipMode craftsmanshipMode,
    required double craftsmanshipValue,
    double storeMarginPercent = 0.0,
  }) {
    final safeWeight = weightGrams < 0 ? 0.0 : weightGrams;
    final baseGoldTotal = spotGramLyd * safeWeight;

    final double craftTotal = switch (craftsmanshipMode) {
      CraftsmanshipMode.fixedLydPerGram => craftsmanshipValue * safeWeight,
      CraftsmanshipMode.percentageOfGold =>
        baseGoldTotal * (craftsmanshipValue / 100.0),
      CraftsmanshipMode.totalFixedLyd => craftsmanshipValue,
    };

    final subTotal = baseGoldTotal + craftTotal;
    final storeMarginTotal = subTotal * (storeMarginPercent / 100.0);
    final grandTotal = subTotal + storeMarginTotal;
    final effectiveGram = safeWeight > 0 ? grandTotal / safeWeight : 0.0;
    final craftPerGram = safeWeight > 0 ? craftTotal / safeWeight : 0.0;
    final markupPercent = baseGoldTotal > 0
        ? ((grandTotal - baseGoldTotal) / baseGoldTotal) * 100.0
        : 0.0;

    return PurchaseCalculation(
      weightGrams: safeWeight,
      spotGramLyd: spotGramLyd,
      baseGoldTotalLyd: baseGoldTotal,
      craftsmanshipTotalLyd: craftTotal,
      craftsmanshipPerGramLyd: craftPerGram,
      storeMarginTotalLyd: storeMarginTotal,
      grandTotalLyd: grandTotal,
      effectiveGramLyd: effectiveGram,
      grandTotalUsd: usdLyd > 0 ? grandTotal / usdLyd : 0.0,
      markupOverSpotPercent: markupPercent,
    );
  }

  ShopComparisonEntry evaluateShopBuyOffer({
    required String shopName,
    required double weightGrams,
    required double offeredTotalLyd,
    required double spotGramLyd,
  }) {
    final safeWeight = weightGrams <= 0 ? 1.0 : weightGrams;
    final effectiveGram = offeredTotalLyd / safeWeight;
    final craftPerGram = effectiveGram - spotGramLyd;
    final markup =
        spotGramLyd > 0 ? ((effectiveGram - spotGramLyd) / spotGramLyd) * 100.0 : 0.0;

    return ShopComparisonEntry(
      shopName: shopName,
      weightGrams: safeWeight,
      offeredTotalLyd: offeredTotalLyd,
      effectiveGramLyd: effectiveGram,
      craftsmanshipPerGramLyd: craftPerGram,
      markupPercent: markup,
    );
  }

  /// Explains the Libyan market paradox:
  /// Local price = Global Ounce × Local FX / Divisor.
  /// A +1% rise in USD/LYD cancels a -1% drop in global gold!
  SensitivityAnalysisResult simulateSensitivity({
    required double baseOunceUsd,
    required double baseUsdLyd,
    required PuritySpec purity,
    required PrecisionMode precisionMode,
    required double ounceChangePercent,
    required double fxChangePercent,
  }) {
    final divisor = purity.divisor(precisionMode);
    final baseGramLyd = divisor > 0 ? (baseOunceUsd / divisor) * baseUsdLyd : 0.0;

    final simOunce = baseOunceUsd * (1.0 + ounceChangePercent / 100.0);
    final simFx = baseUsdLyd * (1.0 + fxChangePercent / 100.0);

    final simGramLyd = divisor > 0 ? (simOunce / divisor) * simFx : 0.0;
    final ounceOnly = divisor > 0 ? (simOunce / divisor) * baseUsdLyd : 0.0;
    final fxOnly = divisor > 0 ? (baseOunceUsd / divisor) * simFx : 0.0;

    final diff = simGramLyd - baseGramLyd;
    final netChangePct = baseGramLyd > 0 ? (diff / baseGramLyd) * 100.0 : 0.0;

    return SensitivityAnalysisResult(
      baseGramLyd: baseGramLyd,
      simulatedGramLyd: simGramLyd,
      ounceChangePercent: ounceChangePercent,
      fxChangePercent: fxChangePercent,
      netLocalChangePercent: netChangePct,
      netLocalDiffLyd: diff,
      ounceOnlyGramLyd: ounceOnly,
      fxOnlyGramLyd: fxOnly,
    );
  }

  /// Compares paying in Cash vs Bank Check/Transfer vs Official rate for any
  /// bullion item or gold weight.
  PaymentModeComparison comparePaymentModes({
    required double weightGrams,
    required PuritySpec purity,
    required double premiumPercent,
    required MarketSnapshot market,
    required PrecisionMode precisionMode,
  }) {
    final divisor = purity.divisor(precisionMode);
    final gramUsd = divisor > 0 ? market.goldOunceUsd / divisor : 0.0;
    final multiplier = 1.0 + (premiumPercent / 100.0);

    final cashTotal = gramUsd * market.parallelCashUsdLyd * weightGrams * multiplier;
    final checkTotal =
        gramUsd * market.checkTransferUsdLyd * weightGrams * multiplier;
    final officialTotal = gramUsd * market.officialUsdLyd * weightGrams * multiplier;

    final checkExtra = checkTotal - cashTotal;
    final checkExtraPct = cashTotal > 0 ? (checkExtra / cashTotal) * 100.0 : 0.0;

    return PaymentModeComparison(
      cashTotalLyd: cashTotal,
      checkTotalLyd: checkTotal,
      officialTotalLyd: officialTotal,
      checkExtraLyd: checkExtra,
      checkExtraPercent: checkExtraPct,
      parallelVsOfficialDiffLyd: cashTotal - officialTotal,
    );
  }

  /// Calculates Islamic Gold Zakat based on 85g pure 24K gold Nisab (2.5%).
  ZakatCalculationResult calculateZakat({
    required Map<KaratPreset, double> holdingsByKaratGrams,
    required double ounceUsd,
    required double usdLyd,
    required PrecisionMode precisionMode,
  }) {
    double totalPure24k = 0;
    for (final entry in holdingsByKaratGrams.entries) {
      final w = entry.value < 0 ? 0.0 : entry.value;
      totalPure24k += w * entry.key.purity;
    }

    final divisor24 = KaratPreset.k24.divisor(precisionMode);
    final gram24Usd = divisor24 > 0 ? ounceUsd / divisor24 : 0.0;
    final gram24Lyd = gram24Usd * usdLyd;

    final isDue = totalPure24k >= zakatNisab24kGrams - 1e-6;
    final shortfall =
        isDue ? 0.0 : (zakatNisab24kGrams - totalPure24k).clamp(0.0, 85.0);
    final zakatPureGrams = isDue ? totalPure24k * zakatRate : 0.0;
    final totalValueLyd = totalPure24k * gram24Lyd;
    final zakatDueLyd = zakatPureGrams * gram24Lyd;
    final zakatDueUsd = usdLyd > 0 ? zakatDueLyd / usdLyd : 0.0;

    final nisabByKarat = <KaratPreset, double>{
      for (final k in KaratPreset.values) k: zakatNisab24kGrams / k.purity,
    };

    return ZakatCalculationResult(
      nisab24kGrams: zakatNisab24kGrams,
      totalPure24kGrams: totalPure24k,
      isZakatDue: isDue,
      shortfall24kGrams: shortfall,
      zakatPure24kGrams: zakatPureGrams,
      totalValueLyd: totalValueLyd,
      zakatDueLyd: zakatDueLyd,
      zakatDueUsd: zakatDueUsd,
      nisabByKarat: nisabByKarat,
    );
  }
}
