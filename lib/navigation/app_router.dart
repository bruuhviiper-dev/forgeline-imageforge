import 'package:go_router/go_router.dart';
import '../core/common/app_state.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/editor/image_editor_screen.dart';
import '../screens/result/result_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/paywall/paywall_screen.dart';
import '../shared/main_shell.dart';

class AppRouter {
  static GoRouter router(AppState appState) => GoRouter(
    initialLocation: appState.onboardingDone ? '/' : '/onboarding',
    redirect: (ctx, state) {
      if (!appState.onboardingDone && state.matchedLocation != '/onboarding') {
        return '/onboarding';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/editor',
        builder: (context, state) {
          final inputPath = state.extra as String? ?? '';
          return ImageEditorScreen(inputPath: inputPath);
        },
      ),
      GoRoute(
        path: '/result',
        builder: (context, state) {
          final extra = state.extra as Map<String, String>? ?? {};
          return ResultScreen(
            outputPath: extra['outputPath'] ?? '',
            operation: extra['operation'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/paywall',
        builder: (context, state) => const PaywallScreen(),
      ),
    ],
  );
}
