import 'dart:async';

import 'auth_service.dart';
import 'notification_service.dart';
import 'product_service.dart';

class AlertWatcherService {
  static Timer? _timer;
  static bool _checking = false;

  static void start() {
    stop();
    if (!AuthService.isSignedIn) return;
    _checkNow();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _checkNow());
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
  }

  static Future<void> _checkNow() async {
    if (_checking || !AuthService.isSignedIn) return;
    _checking = true;
    try {
      final alerts = await ProductService.fetchAlerts();
      for (final alert in alerts.where((alert) => alert.triggered)) {
        await NotificationService.showPriceDrop(alert);
      }
    } catch (_) {
    } finally {
      _checking = false;
    }
  }
}
