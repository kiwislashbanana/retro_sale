import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/alerts_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/settings_screen.dart';
import 'services/alert_watcher_service.dart';
import 'services/auth_service.dart';
import 'services/currency_service.dart';
import 'services/localization_service.dart';
import 'services/notification_service.dart';
import 'services/product_service.dart';
import 'services/push_token_service.dart';
import 'generated/l10n.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await NotificationService.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => MyAppState();

  static MyAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<MyAppState>();
}

class MyAppState extends State<MyApp> {
  late Locale _locale;
  bool priceDropAlerts = true;
  bool verifiedFirst = true;
  bool collectorXp = true;
  bool darkTheme = false;
  String selectedCurrency = 'USD';
  Map<String, double> exchangeRates = const {'USD': 1.0};
  bool _sessionReady = false;

  @override
  void initState() {
    super.initState();
    _locale = LocalizationService.getLocale(LocalizationService.russian);
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    selectedCurrency = prefs.getString('selected_currency') ?? 'USD';
    darkTheme = prefs.getBool('dark_theme') ?? false;
    if (!CurrencyService.supportedCurrencies.contains(selectedCurrency)) {
      selectedCurrency = 'USD';
    }
    await refreshExchangeRates();
    await AuthService.restoreSession();
    if (AuthService.isSignedIn) {
      try {
        await ProductService.updateUserSettings(currency: selectedCurrency);
      } catch (_) {
        // UI still works with the local preference if backend sync is offline.
      }
      await PushTokenService.registerDevice();
      AlertWatcherService.start();
    }
    if (!mounted) return;
    setState(() => _sessionReady = true);
  }

  void setLocale(Locale locale) {
    setState(() {
      _locale = locale;
    });
  }

  void setPriceDropAlerts(bool value) {
    setState(() => priceDropAlerts = value);
    if (value) {
      AlertWatcherService.start();
    } else {
      AlertWatcherService.stop();
    }
  }

  void setVerifiedFirst(bool value) => setState(() => verifiedFirst = value);
  void setCollectorXp(bool value) => setState(() => collectorXp = value);

  Future<void> setDarkTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_theme', value);
    setState(() => darkTheme = value);
  }

  Future<void> setCurrency(String value) async {
    final normalized = value.toUpperCase();
    if (!CurrencyService.supportedCurrencies.contains(normalized)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_currency', normalized);
    setState(() => selectedCurrency = normalized);
    await refreshExchangeRates();
    try {
      await ProductService.updateUserSettings(currency: normalized);
    } catch (_) {
      // Local preference is enough for UI; backend sync will retry on next change.
    }
  }

  Future<void> refreshExchangeRates() async {
    try {
      final rates = await ProductService.fetchExchangeRates();
      if (!mounted) {
        exchangeRates = {'USD': 1.0, ...rates};
        return;
      }
      setState(() => exchangeRates = {'USD': 1.0, ...rates});
    } catch (_) {
      const fallback = {
        'USD': 1.0,
        'EUR': 0.92,
        'KZT': 520.0,
        'RUB': 90.0,
        'JPY': 155.0,
        'GBP': 0.78,
      };
      if (!mounted) {
        exchangeRates = fallback;
        return;
      }
      setState(() => exchangeRates = fallback);
    }
  }

  String money(num value, {String from = 'USD'}) {
    return CurrencyService.format(
      amount: value.toDouble(),
      from: from,
      to: selectedCurrency,
      usdRates: exchangeRates,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_sessionReady) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: darkTheme ? ThemeMode.dark : ThemeMode.light,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Retro Finder',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: darkTheme ? ThemeMode.dark : ThemeMode.light,
      locale: _locale,
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      home: AuthService.isSignedIn ? const HomeScreen() : const LoginScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
        '/favorites': (context) => const FavoritesScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/alerts': (context) => const AlertsScreen(),
        '/orders': (context) => const OrdersScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}
