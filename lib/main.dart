import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'l10n/app_localizations.dart';
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reminder_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/plant_identify_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stats_screen.dart';
import 'services/causal_service.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'utils/constants.dart';
import 'providers/map_provider.dart';
import 'providers/weather_provider.dart';
import 'screens/map_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Init notification channel + timezone DB before anything else
  await NotificationService.instance.init();

  try {
    await dotenv.load(fileName: ".env");
  } catch (_) {
    // Release builds should provide public client config with --dart-define.
  }

  // Very fast initializations before runApp
  final localeProvider = LocaleProvider();
  await localeProvider.loadSaved();

  final bool savedIsDark = await ThemeProvider.getSavedTheme();
  final themeProvider = ThemeProvider(savedIsDark);

  const envSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const envSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  final dotenvValues = dotenv.isInitialized
      ? dotenv.env
      : const <String, String>{};
  final String supabaseUrl = envSupabaseUrl.isNotEmpty
      ? envSupabaseUrl
      : dotenvValues['SUPABASE_URL'] ?? AppConstants.supabaseUrl;
  final String supabaseAnonKey = envSupabaseAnonKey.isNotEmpty
      ? envSupabaseAnonKey
      : dotenvValues['SUPABASE_ANON_KEY'] ?? AppConstants.supabaseAnonKey;

  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    } catch (e) {
      debugPrint('⚠️ Supabase Connection Failed: $e');
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: localeProvider),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => MapProvider()),
        ChangeNotifierProvider(create: (_) => WeatherProvider()),
      ],
      child: const PlantPulseApp(),
    ),
  );

  // Heavy init after first frame
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    // --- Session Guard Deployment ---
    // Supabase initialized earlier in main()

    final causalService = CausalService();
    await causalService.init();

    try {
      final dbService = DatabaseService();
      await dbService.syncOfflineScans();
    } catch (e) {
      debugPrint('Offline scan sync skipped: $e');
    }
  });
}

class PlantPulseApp extends StatelessWidget {
  const PlantPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final locale = context.watch<LocaleProvider>().locale;

    // Apply dynamic status bar/nav bar brightness based on current theme
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: themeProvider.isDarkMode
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: themeProvider.isDarkMode
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: themeProvider.isDarkMode
            ? const Color(0xFF0A1108)
            : ThemeProvider.lightBackground,
        systemNavigationBarIconBrightness: themeProvider.isDarkMode
            ? Brightness.light
            : Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'PlantPulse',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.currentTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      initialRoute: '/',
      builder: (context, child) {
        return AnimatedTheme(
          data: themeProvider.currentTheme,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          child: child ?? const SizedBox.shrink(),
        );
      },
      routes: {
        '/': (context) => const SplashScreen(),
        '/auth': (context) => const AuthScreen(),
        '/home': (context) => const HomeScreen(),
        '/map': (context) => const MapScreen(),
        '/scanner': (context) => const ScannerScreen(),
        '/history': (context) => const HistoryScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/reminders': (context) => const ReminderScreen(),
        '/stats': (context) => const StatsScreen(),
        '/plant-identify': (context) => const PlantIdentifyScreen(),
      },
    );
  }
}
