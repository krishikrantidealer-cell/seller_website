import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/di/injection_container.dart';
import 'core/localization/dynamic_translation_service.dart';
import 'core/localization/language_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/tracking/attribution_service.dart';
import 'core/tracking/consent_service.dart';
import 'core/utils/web_url_helper.dart';
import 'data/services/merchandising_service.dart';
import 'domain/repositories/category_repository.dart';
import 'domain/repositories/product_repository.dart';
import 'logic/category/category_bloc.dart';
import 'logic/category/category_event.dart';
import 'logic/product/product_bloc.dart';
import 'logic/product/product_event.dart';
import 'presentation/shell/main_shell_view.dart';
import 'presentation/widgets/app_product_image.dart';
import 'presentation/widgets/cookie_consent_banner.dart';
import 'presentation/widgets/floating_whatsapp_button.dart';
import 'presentation/widgets/hero_banner_carousel.dart';

void main() async {
  WebUrlHelper.captureInitialUrl();
  WebUrlHelper.attachNavigator(SellerWebsiteApp.rootNavigatorKey);
  WidgetsFlutterBinding.ensureInitialized();
  await InjectionContainer.instance.init();
  await Future.wait([
    ConsentService.instance.init(),
    AttributionService.instance.init(),
    LanguageController.instance.init(),
  ]);
  MerchandisingController.instance.init();
  runApp(const SellerWebsiteApp());
}

class SellerWebsiteApp extends StatelessWidget {
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();

  final CategoryRepository? categoryRepository;
  final ProductRepository? productRepository;

  const SellerWebsiteApp({
    super.key,
    this.categoryRepository,
    this.productRepository,
  });

  @override
  Widget build(BuildContext context) {
    final categoryRepo =
        categoryRepository ?? InjectionContainer.instance.categoryRepository;
    final productRepo =
        productRepository ?? InjectionContainer.instance.productRepository;

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<CategoryRepository>.value(value: categoryRepo),
        RepositoryProvider<ProductRepository>.value(value: productRepo),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CategoryBloc>(
            create: (ctx) => CategoryBloc(
              categoryRepository: ctx.read<CategoryRepository>(),
            )..add(const InitializeCategories()),
          ),
          BlocProvider<ProductBloc>(
            create: (ctx) => ProductBloc(
              productRepository: ctx.read<ProductRepository>(),
            )..add(const InitializeProducts()),
          ),
        ],
        child: AnimatedBuilder(
          animation: LanguageController.instance,
          builder: (context, _) {
            return MaterialApp(
              navigatorKey: rootNavigatorKey,
              title: 'EBS Essential BioCrop Science | Agriculture E-Commerce',
              debugShowCheckedModeBanner: false,
              locale: Locale(LanguageController.instance.current.code),
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: LanguageController.supportedLanguages
                  .map((l) => Locale(l.code))
                  .toList(),
              theme: AppTheme.lightTheme,
              scrollBehavior: const AppScrollBehavior(),
              navigatorObservers: [
                AppProductImage.routeObserver,
                HeroBannerCarousel.routeObserver,
              ],
              home: const MainShellView(),
              builder: (context, child) {
                return Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (context) => Stack(
                        children: [
                          if (child != null) SelectionArea(child: child),
                          const FloatingWhatsAppButton(),
                          const _TranslationProgressOverlay(),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _TranslationProgressOverlay extends StatelessWidget {
  const _TranslationProgressOverlay();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LanguageController.instance,
        DynamicTranslationService.instance,
      ]),
      builder: (context, _) {
        final active = DynamicTranslationService.instance.isTranslating;
        final lang = LanguageController.instance.current;
        return IgnorePointer(
          ignoring: !active,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: active ? 1.0 : 0.0,
            child: Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFC81E1E)),
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1917).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            'Translating to ${lang.nativeName}...',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const CookieConsentBanner(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
