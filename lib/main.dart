import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/common/app_state.dart';
import 'core/billing/purchase_service.dart';
import 'core/theme/app_theme.dart';
import 'data/image_repository.dart';
import 'navigation/app_router.dart';
import 'services/image_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  final purchaseService = PurchaseService();
  await appState.init();
  await purchaseService.init();
  final repo = ImageRepository();
  await repo.init();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: purchaseService),
        Provider<ImageRepository>.value(value: repo),
        Provider<ImageService>(create: (_) => ImageService()),
      ],
      child: ImageForgeApp(appState: appState),
    ),
  );
}

class ImageForgeApp extends StatefulWidget {
  final AppState appState;
  const ImageForgeApp({super.key, required this.appState});

  @override
  State<ImageForgeApp> createState() => _ImageForgeAppState();
}

class _ImageForgeAppState extends State<ImageForgeApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    // Cache the router so it is not recreated on every AppState rebuild.
    // Recreating GoRouter destroys navigation history (bug: result screen disappears).
    _router = AppRouter.router(widget.appState);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp.router(
      title: 'ImageForge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: state.themeMode,
      routerConfig: _router,
    );
  }
}
