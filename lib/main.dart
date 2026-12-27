import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'config/routes/app_routes.dart';
import 'core/bloc/app_preferences_cubit.dart';
import 'core/data/hive_database.dart';
import 'core/localization/app_localizations.dart';
import 'core/service_locator.dart' as di;
import 'core/theme/app_theme.dart';
import 'features/audit_log/presentation/bloc/audit_log_cubit.dart';
import 'features/billing/presentation/bloc/billing_bloc.dart';
import 'features/credit/presentation/bloc/credit_bloc.dart';
import 'features/credit/presentation/bloc/credit_event.dart';
import 'features/product/presentation/bloc/product_bloc.dart';
import 'features/sales/presentation/bloc/sales_bloc.dart';
import 'features/sales/presentation/bloc/sales_event.dart';
import 'features/shop/presentation/bloc/shop_bloc.dart';
import 'features/settings/presentation/bloc/printer_bloc.dart';
import 'features/settings/presentation/bloc/printer_event.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveDatabase.init();
  await di.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AppPreferencesCubit>(
          create: (context) => AppPreferencesCubit(),
        ),
        BlocProvider<ProductBloc>(
            create: (context) => di.sl<ProductBloc>()..add(LoadProducts())),
        BlocProvider<ShopBloc>(
            create: (context) => di.sl<ShopBloc>()..add(LoadShopEvent())),
        BlocProvider<BillingBloc>(
            create: (context) => di.sl<BillingBloc>()),
        BlocProvider<SalesBloc>(
            create: (context) => di.sl<SalesBloc>()..add(LoadSalesEvent())),
        BlocProvider<CreditBloc>(
            create: (context) => di.sl<CreditBloc>()..add(LoadCreditsEvent())),
        BlocProvider<AuditLogCubit>(
            create: (context) => di.sl<AuditLogCubit>()..loadLogs()),
        BlocProvider<PrinterBloc>(
            create: (context) => di.sl<PrinterBloc>()..add(InitPrinterEvent())),
      ],
      child: BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
        builder: (context, prefs) {
          return MaterialApp.router(
            title: 'DOKANI',
            theme: AppTheme.getTheme(prefs.primaryColor),
            locale: prefs.locale,
            supportedLocales: const [
              Locale('ar'),
              Locale('fr'),
            ],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: router,
            debugShowCheckedModeBanner: false,
            builder: (context, child) {
              if (!kIsWeb || child == null) return child ?? const SizedBox();
              return LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth <= 520) return child;
                  return Container(
                    color: const Color(0xFF0F172A),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Container(
                      width: 412,
                      height: constraints.maxHeight - 32,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black54,
                            blurRadius: 30,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: child,
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
