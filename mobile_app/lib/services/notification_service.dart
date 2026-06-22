import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/deal_alert.dart';
import 'currency_service.dart';
import 'product_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static final Set<String> _shownAlertKeys = {};

  static Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings);

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(_priceAlertChannel);
    await android?.requestNotificationsPermission();

    final prefs = await SharedPreferences.getInstance();
    _shownAlertKeys.addAll(prefs.getStringList('shown_alert_keys') ?? const []);
    final legacyIds = prefs.getStringList('shown_alert_ids') ?? const [];
    _shownAlertKeys.addAll(legacyIds.map((id) => 'legacy_$id'));
  }

  static Future<void> showPriceDrop(DealAlert alert) async {
    if (!alert.triggered || !alert.enabled || alert.id == 0) return;

    final alertKey = '${alert.id}_${alert.price}_${alert.item?.id ?? 0}';
    if (_shownAlertKeys.contains(alertKey)) return;

    final prefs = await SharedPreferences.getInstance();
    final currency = prefs.getString('selected_currency') ?? 'USD';
    var rates = const {'USD': 1.0};
    try {
      rates = await ProductService.fetchExchangeRates();
    } catch (_) {
      rates = const {
        'USD': 1.0,
        'EUR': 0.92,
        'KZT': 520.0,
        'RUB': 90.0,
        'JPY': 155.0,
        'GBP': 0.78,
      };
    }
    final price = CurrencyService.format(
      amount: alert.price.toDouble(),
      from: 'USD',
      to: currency,
      usdRates: rates,
    );

    await _plugin.show(
      alertKey.hashCode & 0x7fffffff,
      'Цена стала лучше',
      '${alert.title}: $price в ${alert.store}',
      _priceAlertDetails,
    );

    _shownAlertKeys.add(alertKey);
    await prefs.setStringList('shown_alert_keys', _shownAlertKeys.toList());
  }

  static Future<void> showRemoteMessage(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? 'Retro Finder';
    final body = notification?.body ?? 'Есть новое уведомление';
    final productId = int.tryParse(
      message.data['product_id']?.toString() ?? '',
    );
    final price = message.data['price']?.toString() ?? '';
    final notificationId = '$productId-$price'.hashCode & 0x7fffffff;

    await _plugin.show(notificationId, title, body, _priceAlertDetails);
  }

  static Future<void> resetForAlert(int alertId) async {
    _shownAlertKeys.removeWhere((key) => key.startsWith('${alertId}_'));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('shown_alert_keys', _shownAlertKeys.toList());
  }

  static const _priceAlertChannel = AndroidNotificationChannel(
    'price_alerts',
    'Отслеживание цен',
    description: 'Уведомления о подходящей цене товара',
    importance: Importance.high,
  );

  static const _priceAlertDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'price_alerts',
      'Отслеживание цен',
      channelDescription: 'Уведомления о подходящей цене товара',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.status,
      visibility: NotificationVisibility.public,
    ),
  );
}
