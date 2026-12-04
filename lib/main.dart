import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/di/injection_container.dart';
import 'core/localization/language_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/web_url_helper.dart';
import 'domain/repositories/category_repository.dart';
import 'domain/repositories/product_repository.dart';
import 'logic/category/category_bloc.dart';
import 'logic/category/category_event.dart';
import 'logic/product/product_bloc.dart';
import 'logic/product/product_event.dart';
import 'presentation/shell/main_shell_view.dart';
import 'presentation/widgets/app_product_image.dart';
import 'presentation/widgets/floating_whatsapp_button.dart';

void main() async {
  WebUrlHelper.captureInitialUrl();
  WidgetsFlutterBinding.ensureInitialized();
  await InjectionContainer.instance.init();
  await LanguageController.instance.init();
  runApp(const SellerWebsiteApp());
}

class SellerWebsiteApp extends StatelessWidget {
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
              title: 'EBS Essential BioCrop Science | Agriculture E-Commerce',
              debugShowCheckedModeBanner: false,
              locale: Locale(LanguageController.instance.current.code),
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: LanguageController.supportedLanguages
                  .map((l) => Locale(l.code))
                  .toList(),
              theme: AppTheme.lightTheme,
              scrollBehavior: const AppScrollBehavior(),
              navigatorObservers: [AppProductImage.routeObserver],
              home: const MainShellView(),
              builder: (context, child) {
                return Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (context) => Stack(
                        children: [
                          ?child,
                          const FloatingWhatsAppButton(),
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
