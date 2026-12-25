import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_gold_libya/domain/models/metal_models.dart';
import 'package:mizan_gold_libya/domain/use_cases/gold_pricing_engine.dart';

void main() {
  test('standard bullion catalog has expected Libyan & Swiss bars', () {
    expect(GoldPricingEngine.standardBullionCatalog.length, greaterThanOrEqualTo(6));
    final ounce = GoldPricingEngine.standardBullionCatalog.first;
    expect(ounce.karat, KaratPreset.k24);
    expect(ounce.weightGrams, closeTo(31.1035, 0.001));
  });
}
