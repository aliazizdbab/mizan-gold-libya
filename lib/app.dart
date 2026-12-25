import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'core/localization/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'ui/core/app_controller.dart';
import 'ui/core/widgets/update_dialog.dart';
import 'ui/features/calculators/calculators_hub_screen.dart';
import 'ui/features/home/home_screen.dart';
import 'ui/features/market/market_screen.dart';
import 'ui/features/merchant/merchant_hub_screen.dart';
import 'ui/features/settings/settings_screen.dart';

class MizanGoldApp extends StatefulWidget {
  const MizanGoldApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<MizanGoldApp> createState() => _MizanGoldAppState();
}

class _MizanGoldAppState extends State<MizanGoldApp> {
  bool _shownStartupUpdatePrompt = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final st = widget.controller.settings;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: st.isArabic ? 'ميزان الذهب ليبيا' : 'Mizan Gold Libya',
          locale: Locale(st.isArabic ? 'ar' : 'en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: st.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: _MainShell(
            controller: widget.controller,
            onCheckPromptUpdate: (ctx) {
              final update = widget.controller.pendingUpdate;
              if (!_shownStartupUpdatePrompt &&
                  update != null &&
                  update.isUpdateAvailable) {
                _shownStartupUpdatePrompt = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (ctx.mounted) {
                    showGitHubUpdateDialog(
                      context: ctx,
                      info: update,
                      updater: widget.controller.updater,
                    );
                  }
                });
              }
            },
          ),
        );
      },
    );
  }
}

class _MainShell extends StatelessWidget {
  const _MainShell({
    required this.controller,
    required this.onCheckPromptUpdate,
  });

  final AppController controller;
  final void Function(BuildContext context) onCheckPromptUpdate;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final st = controller.settings;
    final hasUpdate = controller.pendingUpdate?.isUpdateAvailable ?? false;

    onCheckPromptUpdate(context);

    final pages = [
      HomeScreen(controller: controller),
      CalculatorsHubScreen(controller: controller),
      MarketScreen(controller: controller),
      MerchantHubScreen(controller: controller),
      SettingsScreen(controller: controller),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 34,
                height: 34,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.appTitle,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    st.isMerchantMode ? s.merchantMode : s.consumerMode,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: st.isMerchantMode
                          ? AppColors.goldBright
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (hasUpdate)
            IconButton(
              tooltip: s.t('تحديث جديد متاح!', 'Update available!'),
              icon: const Badge(
                child: Icon(Icons.system_update_rounded,
                    color: AppColors.goldBright),
              ),
              onPressed: () {
                final info = controller.pendingUpdate;
                if (info != null) {
                  showGitHubUpdateDialog(
                    context: context,
                    info: info,
                    updater: controller.updater,
                  );
                }
              },
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ActionChip(
              avatar: Icon(
                st.isMerchantMode
                    ? Icons.storefront_rounded
                    : Icons.person_outline_rounded,
                size: 16,
                color: AppColors.goldBright,
              ),
              label: Text(
                st.isMerchantMode ? s.t('تاجر', 'Pro') : s.t('مستهلك', 'User'),
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                await controller.toggleMerchantMode();
                if (controller.settings.isMerchantMode) {
                  controller.selectTab(3);
                }
              },
            ),
          ),
          IconButton(
            tooltip: s.t('تبديل الثيم', 'Toggle Theme'),
            icon: Icon(
              st.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 20,
            ),
            onPressed: controller.toggleTheme,
          ),
        ],
      ),
      body: controller.isReady
          ? IndexedStack(
              index: controller.selectedTabIndex,
              children: pages,
            )
          : const Center(child: CircularProgressIndicator()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: controller.selectedTabIndex,
        onDestinationSelected: (idx) {
          if (idx == 3 && !controller.settings.isMerchantMode) {
            controller.toggleMerchantMode();
          }
          controller.selectTab(idx);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.calculate_outlined),
            selectedIcon: const Icon(Icons.calculate_rounded),
            label: s.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: s.navCalculators,
          ),
          NavigationDestination(
            icon: const Icon(Icons.candlestick_chart_outlined),
            selectedIcon: const Icon(Icons.candlestick_chart_rounded),
            label: s.navMarket,
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront_rounded),
            label: s.navMerchant,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: s.navSettings,
          ),
        ],
      ),
    );
  }
}
