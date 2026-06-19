import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:go_router/go_router.dart';

import 'package:safo/core/security/auth_state.dart' as core;

import 'package:safo/core/security/key_session_manager.dart';

import 'package:safo/di/injection.dart';

import 'package:safo/domain/repositories/document_repository.dart';

import 'package:safo/features/auth/cubit/auth_cubit.dart';

import 'package:safo/features/auth/screens/setup_pin_screen.dart';

import 'package:safo/features/auth/screens/splash_screen.dart';

import 'package:safo/features/auth/screens/unlock_pin_screen.dart';

import 'package:safo/features/backup/cubit/backup_cubit.dart';

import 'package:safo/features/backup/data/auto_backup_coordinator.dart';

import 'package:safo/features/backup/screens/backup_settings_screen.dart';

import 'package:safo/features/onboarding/screens/onboarding_screen.dart';

import 'package:safo/features/scan/cubit/scan_cubit.dart';

import 'package:safo/features/scan/domain/capture_mode.dart';

import 'package:safo/features/scan/domain/document_import_service.dart';

import 'package:safo/features/scan/domain/document_scanner_service.dart';

import 'package:safo/features/scan/screens/save_document_screen.dart';

import 'package:safo/features/scan/screens/scan_preview_screen.dart';

import 'package:safo/features/scan/screens/scan_type_screen.dart';

import 'package:safo/features/settings/cubit/settings_cubit.dart';

import 'package:safo/features/settings/screens/settings_screen.dart';

import 'package:safo/features/subscription/cubit/subscription_cubit.dart';
import 'package:safo/features/subscription/domain/subscription_repository.dart';

import 'package:safo/features/subscription/widgets/paywall_screen.dart';

import 'package:safo/features/vault/cubit/vault_cubit.dart';

import 'package:safo/features/vault/screens/document_detail_screen.dart';

import 'package:safo/features/vault/screens/vault_home_screen.dart';

import 'package:safo/ui/theme/app_theme.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:safo/l10n/app_localizations.dart';
import 'package:safo/features/preferences/cubit/app_preferences_cubit.dart';
import 'package:safo/features/preferences/cubit/app_preferences_state.dart';
import 'package:shared_preferences/shared_preferences.dart';



class SafoApp extends StatefulWidget {

  const SafoApp({super.key});



  @override

  State<SafoApp> createState() => _SafoAppState();

}



class _SafoAppState extends State<SafoApp> with WidgetsBindingObserver {

  late final AuthCubit _authCubit;

  late final VaultCubit _vaultCubit;

  late final SubscriptionCubit _subscriptionCubit;
  late final AppPreferencesCubit _appPreferencesCubit;

  late final GoRouter _router;



  @override

  void initState() {

    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _authCubit = getIt<AuthCubit>()..initialize();

    _vaultCubit = getIt<VaultCubit>();
    _subscriptionCubit = getIt<SubscriptionCubit>();
    _appPreferencesCubit = getIt<AppPreferencesCubit>();



    _router = GoRouter(

      initialLocation: '/',

      refreshListenable: _AuthRouterRefresh(_authCubit),

      redirect: _redirect,

      routes: _buildRoutes(),

    );

  }



  @override

  void didChangeAppLifecycleState(AppLifecycleState state) {

    getIt<KeySessionManager>().onAppLifecycleChanged(state);

    if (state == AppLifecycleState.resumed) {

      getIt<AutoBackupCoordinator>().onAppResumed();

    }

  }



  String? _redirect(BuildContext context, GoRouterState state) {

    if (!_authCubit.state.isInitialized) return null;



    final auth = _authCubit.state.authState;

    final path = state.matchedLocation;

    final prefs = getIt<SharedPreferences>();

    final onboardingDone = prefs.getBool('onboarding_done') ?? false;



    if (!onboardingDone && path != '/onboarding') {

      return '/onboarding';

    }



    if (auth == core.AuthState.setupRequired &&

        path != '/setup-pin' &&

        path != '/onboarding') {

      return '/setup-pin';

    }



    if (auth == core.AuthState.locked &&

        path != '/unlock' &&

        path != '/setup-pin' &&

        path != '/onboarding') {

      return '/unlock';

    }



    if (auth == core.AuthState.unlocked &&

        (path == '/setup-pin' ||

            path == '/unlock' ||

            path == '/' ||

            path == '/onboarding')) {

      return '/vault';

    }



    return null;

  }



  List<RouteBase> _buildRoutes() {

    return [

      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),

      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),

      GoRoute(path: '/setup-pin', builder: (_, _) => const SetupPinScreen()),

      GoRoute(path: '/unlock', builder: (_, _) => const UnlockPinScreen()),

      GoRoute(

        path: '/paywall',

        builder: (_, _) => BlocProvider.value(

          value: _subscriptionCubit,

          child: const PaywallScreen(),

        ),

      ),



      ShellRoute(

        builder: (context, state, child) => MultiBlocProvider(

          providers: [

            BlocProvider.value(value: _vaultCubit),

            BlocProvider.value(value: _subscriptionCubit),

            RepositoryProvider.value(

              value: getIt<DocumentRepository>(),

            ),

          ],

          child: child,

        ),

        routes: [

          GoRoute(

            path: '/vault',

            builder: (_, _) => const VaultHomeScreen(),

          ),

          GoRoute(

            path: '/vault/:uuid',

            builder: (_, state) =>

                DocumentDetailScreen(uuid: state.pathParameters['uuid']!),

          ),

          GoRoute(

            path: '/settings',

            builder: (_, _) => BlocProvider(

              create: (_) => getIt<SettingsCubit>(),

              child: const SettingsScreen(),

            ),

          ),

          GoRoute(

            path: '/settings/backup',

            builder: (_, _) => BlocProvider(

              create: (_) => getIt<BackupCubit>(),

              child: const BackupSettingsScreen(),

            ),

          ),

          ShellRoute(

            builder: (context, state, child) => BlocProvider(

              create: (_) => ScanCubit(

                getIt<DocumentScannerService>(),

                getIt<DocumentImportService>(),

                getIt<DocumentRepository>(),

              ),

              child: child,

            ),

            routes: [

              GoRoute(

                path: '/scan/type',

                builder: (_, _) => const ScanTypeScreen(),

              ),

              GoRoute(

                path: '/import/type',

                builder: (_, _) =>

                    const ScanTypeScreen(captureMode: CaptureMode.import),

              ),

              GoRoute(

                path: '/scan/preview',

                builder: (_, _) => const ScanPreviewScreen(),

              ),

              GoRoute(

                path: '/scan/save',

                builder: (_, _) => const SaveDocumentScreen(),

              ),

            ],

          ),

        ],

      ),

    ];

  }



  @override

  void dispose() {

    WidgetsBinding.instance.removeObserver(this);

    _authCubit.close();

    _vaultCubit.close();
    _subscriptionCubit.close();
    _appPreferencesCubit.close();
    getIt<SubscriptionRepository>().dispose();

    getIt<KeySessionManager>().dispose();

    super.dispose();

  }



  @override

  Widget build(BuildContext context) {

    return MultiBlocProvider(

      providers: [
        BlocProvider.value(value: _authCubit),
        BlocProvider.value(value: _subscriptionCubit),
        BlocProvider.value(value: _appPreferencesCubit),
      ],
      child: BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
        builder: (context, prefsState) {
          return MaterialApp.router(
            title: 'Safe Folio',
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: prefsState.themeMode,
            locale: prefsState.locale,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('vi', ''),
              Locale('en', ''),
            ],
            routerConfig: _router,
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }

}



class _AuthRouterRefresh extends ChangeNotifier {

  _AuthRouterRefresh(this._cubit) {

    _cubit.stream.listen((_) => notifyListeners());

  }



  final AuthCubit _cubit;

}


