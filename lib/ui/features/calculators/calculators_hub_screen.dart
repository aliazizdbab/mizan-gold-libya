import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../core/app_controller.dart';
import 'bullion_payment_view.dart';
import 'buy_gold_view.dart';
import 'piece_cart_view.dart';
import 'sensitivity_view.dart';
import 'zakat_view.dart';

class CalculatorsHubScreen extends StatelessWidget {
  const CalculatorsHubScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(
                icon: const Icon(Icons.scale_rounded, size: 18),
                text: s.t('القطعة والسلة', 'Piece & Cart'),
              ),
              Tab(
                icon: const Icon(Icons.shopping_cart_checkout_rounded, size: 18),
                text: s.t('شراء جديد/مستعمل', 'Buy & Compare'),
              ),
              Tab(
                icon: const Icon(Icons.insights_rounded, size: 18),
                text: s.t('تفسير السوق', 'Sensitivity'),
              ),
              Tab(
                icon: const Icon(Icons.monetization_on_rounded, size: 18),
                text: s.t('السبائك والصك', 'Bullion & Check'),
              ),
              Tab(
                icon: const Icon(Icons.volunteer_activism_rounded, size: 18),
                text: s.t('زكاة الذهب', 'Zakat'),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                PieceCartView(controller: controller),
                BuyGoldView(controller: controller),
                SensitivityView(controller: controller),
                BullionPaymentView(controller: controller),
                ZakatView(controller: controller),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
