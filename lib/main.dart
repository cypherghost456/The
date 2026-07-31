import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:provider/provider.dart';
import 'dart:developer';
import 'config/feature_flags.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/login_screen.dart';
import 'overlay_main.dart';
import 'services/ai_service.dart';
import 'services/auth_service.dart';
import 'services/shizuku_service.dart';
import 'services/screen_automation_service.dart';
import 'services/telegram_service.dart';
import 'services/app_launcher_service.dart';
import 'services/notification_service.dart';
import 'services/wake_word_service.dart';

@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        canvasColor: Colors.transparent,
        scaffoldBackgroundColor: Colors.transparent,
        cardColor: const Color(0xFF1B263B),
        dialogBackgroundColor: Colors.transparent,
        primaryColor: const Color(0xFFE0E1DD),
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE0E1DD),
          surface: Color(0xFF0D1B2A),
          onSurface: Color(0xFFE0E1DD),
          onPrimary: Color(0xFF1B263B),
        ),
      ),
      builder: (context, child) {
        return Container(color: Colors.transparent, child: child);
      },
      home: const OverlayApp(),
    ),
  );
}

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);

void Function(String task)? onOverlayTask;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (FeatureFlags.floatingOverlayEnabled) {
    FlutterOverlayWindow.overlayListener.listen((event) {
      log("Main app received from overlay: $event");
      if (event is String && event.trim().isNotEmpty) {
        if (onOverlayTask != null) {
          onOverlayTask!(event.trim());
        } else {
          log("Warning: overlay task received but no handler registered yet");
        }
      }
    });
  }

  final prefs = await SharedPreferences.getInstance();
  final themeStr = prefs.getString('theme_mode') ?? 'system';
  themeNotifier.value = ThemeMode.values.firstWhere(
    (e) => e.toString().split('.').last == themeStr,
    orElse: () => ThemeMode.system,
  );

  final onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;

  // Initialize services
  final aiService = AiService();
  await aiService.init();

  final appLauncher = AppLauncherService();
  appLauncher.init(); // Pre-cache apps in background

  final notificationService = NotificationService();
  await notificationService.init();
  
  final authService = AuthService();
  await authService.init();

  final wakeWordService = WakeWordService();
  await wakeWordService.init();
  if (onboardingCompleted) {
    wakeWordService.startListening();
  }

  if (onboardingCompleted) {
    notificationService.showPersistentAssistantNotification();
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: authService),
        Provider<AiService>.value(value: aiService),
        Provider<AppLauncherService>.value(value: appLauncher),
        Provider<NotificationService>.value(value: notificationService),
        Provider<ShizukuService>(create: (_) => ShizukuService()),
        Provider<ScreenAutomationService>(
          create: (_) => ScreenAutomationService(),
        ),
        Provider<TelegramService>(create: (_) => TelegramService()),
        Provider<WakeWordService>.value(value: wakeWordService),
      ],
      child: AgentCypherApp(onboardingCompleted: onboardingCompleted),
    ),
  );
}

class AgentCypherApp extends StatelessWidget {
  final bool onboardingCompleted;
  const AgentCypherApp({super.key, required this.onboardingCompleted});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, ThemeMode currentMode, child) {
        return MaterialApp(
          title: 'Agent Cypher',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          
          // --- LIGHT THEME (Old Money - Cream & Navy) ---
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            primaryColor: const Color(0xFF1B263B),
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF1B263B),
              secondary: const Color(0xFF8D7B68),
              surface: const Color(0xFFFDFCF0),
              onSurface: const Color(0xFF1B263B),
              primaryContainer: const Color(0xFFE0E1DD),
            ),
            scaffoldBackgroundColor: const Color(0xFFFDFCF0),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFFDFCF0),
              elevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                color: Color(0xFF1B263B),
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            cardTheme: CardTheme(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: const Color(0xFF1B263B).withOpacity(0.05)),
              ),
            ),
          ),

          // --- DARK THEME (Old Money - Deep Charcoal & Silver) ---
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            primaryColor: const Color(0xFFE0E1DD),
            colorScheme: ColorScheme.dark(
              primary: const Color(0xFFE0E1DD),
              secondary: const Color(0xFF415A77),
              surface: const Color(0xFF0D1B2A),
              onSurface: const Color(0xFFE0E1DD),
              primaryContainer: const Color(0xFF1B263B),
            ),
            scaffoldBackgroundColor: const Color(0xFF0D1B2A),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF0D1B2A),
              elevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                color: Color(0xFFE0E1DD),
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            cardTheme: CardTheme(
              color: const Color(0xFF1B263B),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: const Color(0xFF415A77).withOpacity(0.3)),
              ),
            ),
          ),
          
          home: Consumer<AuthService>(
            builder: (context, auth, _) {
              if (!auth.isAuthenticated) {
                return const LoginScreen();
              }
              return onboardingCompleted
                  ? const HomeScreen()
                  : const OnboardingScreen();
            },
          ),
        );
      },
    );
  }
}
