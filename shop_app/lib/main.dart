import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'models/giveaway.dart';
import 'screens/cabinet/giveaway_public_screen.dart';
import 'state/app_controller.dart';
import 'theme.dart';

void main() {
  final controller = AppController()..init();
  runApp(MyApp(controller: controller));
}

class MyApp extends StatefulWidget {
  final AppController? controller;

  const MyApp({super.key, this.controller});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? (AppController()..init());
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    var routeName = settings.name ?? '/';
    if (routeName == '/' && Uri.base.fragment.isNotEmpty) {
      routeName = Uri.base.fragment;
    }
    if (routeName.startsWith('/giveaway/')) {
      final payload = routeName.substring('/giveaway/'.length);
      final giveaway = Giveaway.fromUrlPayload(payload);
      if (giveaway != null) {
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => GiveawayPublicScreen(giveaway: giveaway),
        );
      }
    }
    return MaterialPageRoute(
      settings: settings,
      builder: (_) => const HomeScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final currentMode = _controller.themeMode;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'INFINITY',
            themeMode: currentMode,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            onGenerateRoute: _onGenerateRoute,
            builder: (context, child) {
              final width = MediaQuery.of(context).size.width;
              if (width > 600) {
                final isDark = currentMode == ThemeMode.dark ||
                    (currentMode == ThemeMode.system &&
                        MediaQuery.of(context).platformBrightness ==
                            Brightness.dark);
                return Scaffold(
                  backgroundColor:
                      isDark ? AppTheme.bgDark : AppTheme.surfaceMutedLight,
                  body: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 480),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.bgDark : AppTheme.bgLight,
                        border: Border.symmetric(
                          vertical: BorderSide(
                            color: isDark
                                ? AppTheme.borderDark
                                : AppTheme.borderLight,
                            width: 1,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.6 : 0.12),
                            blurRadius: 24,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                );
              }
              return child ?? const SizedBox.shrink();
            },
          );
        },
      ),
    );
  }
}
