import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/item.dart';
import '../models/deal_alert.dart';
import '../models/order.dart';
import '../models/product_offer.dart';
import 'auth_service.dart';

class ProductService {
  static int get _userId {
    final userId = AuthService.currentUserId;
    if (userId == null) {
      throw Exception('Login required');
    }
    return userId;
  }

  static Exception _requestFailure(http.Response response, String fallback) {
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Exception(data['detail']?.toString() ?? fallback);
    } catch (_) {
      return Exception(fallback);
    }
  }

  static Future<List<Item>> fetchProducts() async {
    final deliveryCountry = AuthService.currentDeliveryCountry ?? 'US';
    final response = await http.get(
      Uri.parse(
        '${AuthService.baseUrl}/products',
      ).replace(queryParameters: {'delivery_country': deliveryCountry}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to load products');
    }

    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((item) => Item.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<ProductComparison> compareProducts(
    String query, {
    String productFilter = 'working',
    bool forceRefresh = false,
  }) async {
    final response = await http.post(
      Uri.parse('${AuthService.baseUrl}/products/compare'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'query': query,
        'product_filter': productFilter,
        'force_refresh': forceRefresh,
        'delivery_country': AuthService.currentDeliveryCountry ?? 'US',
      }),
    );

    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to compare products');
    }

    return ProductComparison.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  static Future<Map<String, dynamic>> fetchDashboard() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/users/$_userId/dashboard'),
      headers: AuthService.authHeaders,
    );

    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to load dashboard');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static Future<Map<String, double>> fetchExchangeRates() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/exchange-rates/latest?base=USD'),
    );

    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to load exchange rates');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rates = data['rates'] as Map<String, dynamic>? ?? const {};
    return rates.map((key, value) => MapEntry(key, (value as num).toDouble()));
  }

  static Future<void> updateUserSettings({required String currency}) async {
    if (!AuthService.isSignedIn) return;
    final response = await http.patch(
      Uri.parse('${AuthService.baseUrl}/users/$_userId/settings'),
      headers: AuthService.authHeaders,
      body: jsonEncode({'currency': currency}),
    );
    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to update settings');
    }
  }

  static Future<void> addToCart(int productId) async {
    final response = await http.post(
      Uri.parse('${AuthService.baseUrl}/cart/$_userId/items'),
      headers: AuthService.authHeaders,
      body: jsonEncode({'product_id': productId, 'quantity': 1}),
    );

    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to add item to cart');
    }
  }

  static Future<void> removeFromCart(int productId) async {
    final response = await http.delete(
      Uri.parse('${AuthService.baseUrl}/cart/$_userId/items/$productId'),
      headers: AuthService.authHeaders,
    );
    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to remove item from cart');
    }
  }

  static Future<void> addToFavorites(int productId) async {
    final response = await http.post(
      Uri.parse('${AuthService.baseUrl}/favorites/$_userId/items'),
      headers: AuthService.authHeaders,
      body: jsonEncode({'product_id': productId}),
    );

    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to add item to favorites');
    }
  }

  static Future<void> removeFromFavorites(int productId) async {
    final response = await http.delete(
      Uri.parse('${AuthService.baseUrl}/favorites/$_userId/items/$productId'),
      headers: AuthService.authHeaders,
    );
    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to remove favorite');
    }
  }

  static Future<List<Item>> fetchFavorites() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/favorites/$_userId'),
      headers: AuthService.authHeaders,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to load favorites');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((item) => Item.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<CartLine>> fetchCart() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/cart/$_userId'),
      headers: AuthService.authHeaders,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to load cart');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? [];
    return items.map((item) {
      final map = item as Map<String, dynamic>;
      return CartLine(
        item: Item.fromJson(map['product'] as Map<String, dynamic>),
        quantity: (map['quantity'] as num).toInt(),
        subtotal: (map['subtotal'] as num).toInt(),
      );
    }).toList();
  }

  static Future<CustomerOrder> checkoutCart() async {
    final response = await http.post(
      Uri.parse('${AuthService.baseUrl}/orders/$_userId'),
      headers: AuthService.authHeaders,
      body: jsonEncode(<String, dynamic>{}),
    );
    if (response.statusCode != 201) {
      throw _requestFailure(response, 'Failed to create order');
    }
    return CustomerOrder.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  static Future<List<CustomerOrder>> fetchOrders() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/orders/$_userId'),
      headers: AuthService.authHeaders,
    );
    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to load orders');
    }
    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((order) => CustomerOrder.fromJson(order as Map<String, dynamic>))
        .toList();
  }

  static Future<List<DealAlert>> fetchAlerts() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/alerts/$_userId'),
      headers: AuthService.authHeaders,
    );
    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to load alerts');
    }
    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((alert) => DealAlert.fromJson(alert as Map<String, dynamic>))
        .toList();
  }

  static Future<DealAlert> saveAlert(String query, {int? targetPrice}) async {
    final response = await http.post(
      Uri.parse('${AuthService.baseUrl}/alerts/$_userId'),
      headers: AuthService.authHeaders,
      body: jsonEncode({
        'query': query,
        'target_price': targetPrice,
        'enabled': true,
      }),
    );
    if (response.statusCode != 201) {
      throw _requestFailure(response, 'Failed to save alert');
    }
    return DealAlert.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  static Future<void> setAlertEnabled(DealAlert alert, bool enabled) async {
    final response = await http.patch(
      Uri.parse('${AuthService.baseUrl}/alerts/$_userId/${alert.id}'),
      headers: AuthService.authHeaders,
      body: jsonEncode({'enabled': enabled}),
    );
    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to update alert');
    }
  }

  static Future<void> removeAlert(int alertId) async {
    final response = await http.delete(
      Uri.parse('${AuthService.baseUrl}/alerts/$_userId/$alertId'),
      headers: AuthService.authHeaders,
    );
    if (response.statusCode != 200) {
      throw _requestFailure(response, 'Failed to remove alert');
    }
  }
}

class CartLine {
  final Item item;
  final int quantity;
  final int subtotal;

  const CartLine({
    required this.item,
    required this.quantity,
    required this.subtotal,
  });
}
