import 'package:material_ui/material_ui.dart';

class AppStrings {
  const AppStrings(this.isArabic);

  final bool isArabic;

  static AppStrings of(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return AppStrings(locale.languageCode == 'ar');
  }

  String t(String ar, String en) => isArabic ? ar : en;

  String get appTitle => t('ميزان الذهب ليبيا', 'Mizan Gold Libya');
  String get navHome => t('الرئيسية', 'Home');
  String get navCalculators => t('الحاسبات', 'Calculators');
  String get navMarket => t('السوق', 'Market');
  String get navMerchant => t('التاجر', 'Merchant');
  String get navSettings => t('الإعدادات', 'Settings');

  String get consumerMode => t('وضع المستهلك', 'Consumer');
  String get merchantMode => t('وضع التاجر', 'Merchant');

  String get parallelCash => t('موازي كاش', 'Parallel Cash');
  String get checkTransfer => t('صك / حوالة', 'Check / Transfer');
  String get officialRate => t('رسمي', 'Official');

  String get gold => t('الذهب', 'Gold');
  String get silver => t('الفضة', 'Silver');
  String get platinum => t('البلاتين', 'Platinum');

  String get spotPrice => t('السعر العالمي المسبوك', 'Global Spot Price');
  String get cleanPiece => t('حاجة نظيفة', 'Clean Reusable');
  String get scrapPiece => t('ذهب كسر', 'Scrap Gold');
  String get excellentSell => t('بيع ممتاز', 'Excellent Offer');
  String get goodSell => t('بيع جيد (متوسط السوق)', 'Good (Market Avg)');
  String get minAcceptable => t('الحد الأدنى المقبول', 'Min Acceptable');

  String get lyd => t('د.ل', 'LYD');
  String get usd => t('دولار', 'USD');
  String get gram => t('غ', 'g');
}
