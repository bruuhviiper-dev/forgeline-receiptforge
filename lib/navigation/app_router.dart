import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/common/app_state.dart';
import '../data/models/receipt.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/scanner/scanner_screen.dart';
import '../screens/receipt_detail/receipt_detail_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/paywall/paywall_screen.dart';
import '../shared/main_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/home',
  redirect: (ctx, state) {
    final appState = ctx.read<AppState>();
    if (!appState.onboardingDone && state.matchedLocation != '/onboarding') {
      return '/onboarding';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (ctx, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/scanner',
      builder: (ctx, state) => const ScannerScreen(),
    ),
    GoRoute(
      path: '/receipt/:id',
      builder: (ctx, state) {
        final receipt = state.extra as Receipt;
        return ReceiptDetailScreen(receipt: receipt);
      },
    ),
    GoRoute(
      path: '/paywall',
      builder: (ctx, state) => const PaywallScreen(),
    ),
    ShellRoute(
      builder: (ctx, state, child) => MainShell(child: child),
      routes: [
        GoRoute(path: '/home',     builder: (ctx, state) => const HomeScreen()),
        GoRoute(path: '/settings', builder: (ctx, state) => const SettingsScreen()),
      ],
    ),
  ],
);
