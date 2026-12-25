import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_gold_libya/data/services/github_update_service.dart';
import 'package:mizan_gold_libya/domain/models/calculation_models.dart';
import 'package:mizan_gold_libya/domain/models/market_snapshot.dart';
import 'package:mizan_gold_libya/domain/models/metal_models.dart';
import 'package:mizan_gold_libya/domain/use_cases/gold_pricing_engine.dart';

void main() {
  const engine = GoldPricingEngine();

  group('GoldPricingEngine — Video Formula & Accuracy', () {
    test('matches worked video example (3568 USD / 41.47 * 11.08 ≈ 953.30 LYD)', () {
      final quote = engine.calculateScrapQuote(
        ounceUsd: 3568.0,
        usdLyd: 11.08,
        purity: PuritySpec.fromPreset(KaratPreset.k18),
        precisionMode: PrecisionMode.videoRounded,
        spreadConfig: const SpreadConfig(),
      );

      expect(quote.divisor, closeTo(41.47, 0.0001));
      expect(quote.spotGramUsd, closeTo(86.0381, 0.001));
      expect(quote.spotGramLyd, closeTo(953.30, 0.01));
      expect(quote.excellentGramLyd, closeTo(939.95, 0.2));
      expect(quote.goodGramLyd, closeTo(935.19, 0.2));
      expect(quote.minAcceptableGramLyd, closeTo(929.47, 0.2));
    });

    test('exact troy ounce mode differs by less than 0.05 LYD from video constant', () {
      final video = engine.calculateScrapQuote(
        ounceUsd: 3568.0,
        usdLyd: 11.08,
        purity: PuritySpec.fromPreset(KaratPreset.k18),
        precisionMode: PrecisionMode.videoRounded,
        spreadConfig: const SpreadConfig(),
      );
      final exact = engine.calculateScrapQuote(
        ounceUsd: 3568.0,
        usdLyd: 11.08,
        purity: PuritySpec.fromPreset(KaratPreset.k18),
        precisionMode: PrecisionMode.exact,
        spreadConfig: const SpreadConfig(),
      );

      expect((video.spotGramLyd - exact.spotGramLyd).abs(), lessThan(0.05));
    });

    test('supports custom fineness and fixed LYD/g spread', () {
      final quote = engine.calculateScrapQuote(
        ounceUsd: 3000.0,
        usdLyd: 10.0,
        purity: PuritySpec.fromCustomFineness(750),
        precisionMode: PrecisionMode.exact,
        spreadConfig: const SpreadConfig(
          unit: SpreadUnit.fixedLydPerGram,
          excellentFixedLyd: 10.0,
          goodFixedLyd: 20.0,
          minAcceptableFixedLyd: 30.0,
        ),
      );
      expect(quote.spotGramLyd - quote.excellentGramLyd, closeTo(10.0, 0.001));
      expect(quote.spotGramLyd - quote.goodGramLyd, closeTo(20.0, 0.001));
      expect(quote.spotGramLyd - quote.minAcceptableGramLyd, closeTo(30.0, 0.001));
    });
  });

  group('Offer Evaluator', () {
    test('classifies aboveSpot, excellent, good, acceptable, and low offers', () {
      const spread = SpreadConfig();
      const spot = 953.30;

      expect(
        engine
            .evaluateMerchantOffer(
              spotGramLyd: spot,
              offeredGramLyd: 955.0,
              spreadConfig: spread,
            )
            .verdict,
        OfferVerdict.aboveSpot,
      );
      expect(
        engine
            .evaluateMerchantOffer(
              spotGramLyd: spot,
              offeredGramLyd: 941.0,
              spreadConfig: spread,
            )
            .verdict,
        OfferVerdict.excellent,
      );
      expect(
        engine
            .evaluateMerchantOffer(
              spotGramLyd: spot,
              offeredGramLyd: 936.0,
              spreadConfig: spread,
            )
            .verdict,
        OfferVerdict.good,
      );
      expect(
        engine
            .evaluateMerchantOffer(
              spotGramLyd: spot,
              offeredGramLyd: 930.0,
              spreadConfig: spread,
            )
            .verdict,
        OfferVerdict.acceptable,
      );
      expect(
        engine
            .evaluateMerchantOffer(
              spotGramLyd: spot,
              offeredGramLyd: 900.0,
              spreadConfig: spread,
            )
            .verdict,
        OfferVerdict.low,
      );
    });
  });

  group('Multi-Piece Cart, Purchase, Sensitivity, Bullion, Zakat', () {
    test('deducts stones and solder loss accurately in cart calculation', () {
      final item = PieceItem(
        id: '1',
        title: 'Ring',
        metal: MetalType.gold,
        purity: PuritySpec.fromPreset(KaratPreset.k18),
        grossWeightGrams: 10.5,
        stoneDeductionGrams: 0.5,
        solderLossPercent: 2.0,
      );
      expect(item.weightAfterStones, closeTo(10.0, 0.0001));
      expect(item.netGoldWeightGrams, closeTo(9.8, 0.0001));

      final summary = engine.calculateCart(
        items: [item],
        market: MarketSnapshot.initial(),
        precisionMode: PrecisionMode.videoRounded,
        spreadConfig: const SpreadConfig(),
      );
      expect(summary.totalNetGrams, closeTo(9.8, 0.0001));
      expect(summary.totalPure24kGrams, closeTo(9.8 * 0.75, 0.0001));
      expect(summary.totalNetLyd, greaterThan(0));
    });

    test('purchase calculator handles fixed LYD/g craftsmanship and margin', () {
      final res = engine.calculatePurchase(
        spotGramLyd: 950.0,
        usdLyd: 11.0,
        weightGrams: 10.0,
        craftsmanshipMode: CraftsmanshipMode.fixedLydPerGram,
        craftsmanshipValue: 50.0,
        storeMarginPercent: 2.0,
      );
      expect(res.baseGoldTotalLyd, closeTo(9500.0, 0.01));
      expect(res.craftsmanshipTotalLyd, closeTo(500.0, 0.01));
      expect(res.storeMarginTotalLyd, closeTo(200.0, 0.01));
      expect(res.grandTotalLyd, closeTo(10200.0, 0.01));
      expect(res.effectiveGramLyd, closeTo(1020.0, 0.01));
    });

    test('sensitivity simulator shows FX rise outweighs smaller global gold drop', () {
      final sim = engine.simulateSensitivity(
        baseOunceUsd: 3568.0,
        baseUsdLyd: 11.08,
        purity: PuritySpec.fromPreset(KaratPreset.k18),
        precisionMode: PrecisionMode.exact,
        ounceChangePercent: -2.0,
        fxChangePercent: 3.5,
      );
      expect(sim.netLocalDiffLyd, greaterThan(0));
      expect(sim.netLocalChangePercent, closeTo(1.43, 0.05));
    });

    test('payment mode comparison computes check premium over cash', () {
      final comp = engine.comparePaymentModes(
        weightGrams: 10.0,
        purity: PuritySpec.fromPreset(KaratPreset.k24),
        premiumPercent: 2.0,
        market: MarketSnapshot.initial(),
        precisionMode: PrecisionMode.exact,
      );
      expect(comp.checkTotalLyd, greaterThan(comp.cashTotalLyd));
      expect(comp.checkExtraLyd, closeTo(comp.checkTotalLyd - comp.cashTotalLyd, 0.01));
    });

    test('zakat calculator enforces 85g 24K Nisab and 2.5% rate', () {
      final below = engine.calculateZakat(
        holdingsByKaratGrams: {KaratPreset.k18: 100.0}, // 75g pure < 85g
        ounceUsd: 3568.0,
        usdLyd: 11.08,
        precisionMode: PrecisionMode.exact,
      );
      expect(below.isZakatDue, isFalse);
      expect(below.shortfall24kGrams, closeTo(10.0, 0.01));

      final above = engine.calculateZakat(
        holdingsByKaratGrams: {KaratPreset.k18: 120.0}, // 90g pure >= 85g
        ounceUsd: 3568.0,
        usdLyd: 11.08,
        precisionMode: PrecisionMode.exact,
      );
      expect(above.isZakatDue, isTrue);
      expect(above.totalPure24kGrams, closeTo(90.0, 0.01));
      expect(above.zakatPure24kGrams, closeTo(2.25, 0.001));
      expect(above.zakatDueLyd, greaterThan(0));
    });
  });

  group('GitHubUpdateService — Semantic Version Comparison', () {
    test('compares semver tags accurately', () {
      expect(GitHubUpdateService.compareSemVer('v1.0.1', '1.0.0'), greaterThan(0));
      expect(GitHubUpdateService.compareSemVer('v1.2.0', '1.1.9'), greaterThan(0));
      expect(GitHubUpdateService.compareSemVer('2.0.0', '1.9.9'), greaterThan(0));
      expect(GitHubUpdateService.compareSemVer('v1.0.0', '1.0.0'), equals(0));
      expect(GitHubUpdateService.compareSemVer('1.0.0', '1.0.1'), lessThan(0));
    });
  });
}
