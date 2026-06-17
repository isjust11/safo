import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/core/security/auth_state.dart' as core;
import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/di/injection.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/auth/screens/setup_pin_screen.dart';
import 'package:safo/features/auth/screens/splash_screen.dart';
import 'package:safo/features/auth/screens/unlock_pin_screen.dart';
import 'package:safo/features/vault/screens/vault_placeholder_screen.dart';
import 'package:safo/ui/theme/app_theme.dart';

class SafoApp extends StatefulWidget {
  const SafoApp({super.key});

  @override
  State<SafoApp> createState() => _SafoAppState();
}

class _SafoAppState extends State<SafoApp> {
  late final AuthCubit _authCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authCubit = getIt<AuthCubit>()..initialize();
    _router = GoRouter(
      initialLocation: '/',
      refreshListenable: _AuthRouterRefresh(_authCubit),
      redirect: (context, state) {
        if (!_authCubit.state.isInitialized) {
          return null;
        }
        final auth = _authCubit.state.authState;
        final path = state.matchedLocation;
        if (auth == core.AuthState.setupRequired && path != '/setup-pin') {
          return '/setup-pin';
        }
        if (auth == core.AuthState.locked && path != '/unlock') {
          return '/unlock';
        }
        if (auth == core.AuthState.unlocked &&
            (path == '/setup-pin' || path == '/unlock' || path == '/')) {
          return '/vault';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
        GoRoute(path: '/setup-pin', builder: (_, _) => const SetupPinScreen()),
        GoRoute(path: '/unlock', builder: (_, _) => const UnlockPinScreen()),
        GoRoute(path: '/vault', builder: (_, _) => const VaultPlaceholderScreen()),
      ],
    );
  }

  @override
  void dispose() {
    _authCubit.close();
    getIt<KeySessionManager>().dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _authCubit,
      child: MaterialApp.router(
        title: 'Safe Folio',
        theme: AppTheme.dark(),
        routerConfig: _router,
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

