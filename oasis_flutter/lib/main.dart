import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'theme/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/device_provider.dart';
import 'providers/wallet_provider.dart';
import 'providers/order_provider.dart';
import 'providers/score_provider.dart';
import 'app_globals.dart';
import 'services/api_service.dart';
import 'services/client_version_service.dart';
import 'services/reminder_service.dart';
import 'services/update_service.dart';
import 'utils/app_logger.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'widgets/disclaimer_dialog.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLogger.init();

  // 启动即异步解析伪装版本号（用户自定义 > 线上最新 > 缓存 > 基线）
  unawaited(ClientVersionService.resolve());

  final apiService = ApiService();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>.value(value: apiService),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider(apiService)),
        ChangeNotifierProvider(create: (_) => DeviceProvider(apiService)),
        ChangeNotifierProvider(create: (_) => OrderProvider(apiService)),
        ChangeNotifierProvider(create: (_) => WalletProvider(apiService)),
        ChangeNotifierProvider(create: (_) => ScoreProvider(apiService)),
        ChangeNotifierProvider(create: (_) => ReminderService()),
      ],
      child: OasisApp(apiService: apiService),
    ),
  );
}

class OasisApp extends StatefulWidget {
  final ApiService apiService;

  const OasisApp({super.key, required this.apiService});

  @override
  State<OasisApp> createState() => _OasisAppState();
}

class _OasisAppState extends State<OasisApp> {
  bool? _disclaimerAccepted;
  String? _lastSyncedToken;

  @override
  void initState() {
    super.initState();
    _checkDisclaimerStatus();
    _autoCheckUpdate();
  }

  void _autoCheckUpdate() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      await UpdateService.autoCheckOnStartup();
    });
  }

  void _syncTokenIfNeeded(String? token) {
    if (token != _lastSyncedToken) {
      _lastSyncedToken = token;
      if (token != null && token.isNotEmpty) {
        widget.apiService.setToken(token);
      } else {
        widget.apiService.clearToken();
      }
    }
  }

  Future<void> _checkDisclaimerStatus() async {
    final accepted = await DisclaimerDialog.isDisclaimerAccepted();
    if (mounted) {
      setState(() {
        _disclaimerAccepted = accepted;
      });

      if (!accepted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showDisclaimerDialog();
        });
      }
    }
  }

  void _showDisclaimerDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => DisclaimerDialog(
        onAccepted: () async {
          Navigator.of(context).pop();
          if (mounted) {
            setState(() {
              _disclaimerAccepted = true;
            });
          }
        },
        onCancelled: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_disclaimerAccepted == null) {
      return const MaterialApp(
        title: 'Oasis-Next',
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return Consumer2<ThemeProvider, AuthProvider>(
      builder: (context, themeProvider, authProvider, _) {
        if (!authProvider.isInitialized) {
          return MaterialApp(
            title: 'Oasis-Next',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.getLightTheme(),
            darkTheme: themeProvider.getDarkTheme(),
            themeMode: themeProvider.themeMode,
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        _syncTokenIfNeeded(authProvider.token);

        if (authProvider.sessionExpired) {
          authProvider.acknowledgeSessionExpired();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
            appScaffoldMessengerKey.currentState?.showSnackBar(
              const SnackBar(content: Text('登录状态已过期，请重新登录')),
            );
          });
        }

        return DynamicColorBuilder(
          builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
            if (themeProvider.useDynamicColor &&
                !themeProvider.isDynamicColorSchemeSame(
                  lightDynamic,
                  darkDynamic,
                )) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                themeProvider.updateDynamicColorScheme(
                  lightDynamic,
                  darkDynamic,
                );
              });
            }

            return MaterialApp(
              title: 'Oasis-Next',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: appScaffoldMessengerKey,
              navigatorKey: appNavigatorKey,
              theme: themeProvider.getLightTheme(),
              darkTheme: themeProvider.getDarkTheme(),
              themeMode: themeProvider.themeMode,
              themeAnimationDuration: const Duration(milliseconds: 200),
              builder: (context, child) {
                final mq = MediaQuery.of(context);
                final effectiveScale = mq.textScaler.scale(1.0) * themeProvider.fontScale;
                return MediaQuery(
                  data: mq.copyWith(
                    textScaler: TextScaler.linear(
                      effectiveScale.clamp(0.8, 1.6),
                    ),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: authProvider.isLoggedIn
                  ? const HomeScreen()
                  : const LoginScreen(),
            );
          },
        );
      },
    );
  }
}
