import 'item.dart';

class DealAlert {
  final int id;
  final Item? item;
  final String query;
  final int? targetPrice;
  final int? currentPrice;
  final bool enabled;
  final bool triggered;

  const DealAlert({
    required this.id,
    required this.item,
    required this.query,
    required this.targetPrice,
    required this.currentPrice,
    required this.enabled,
    required this.triggered,
  });

  factory DealAlert.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>?;
    return DealAlert(
      id: (json['id'] as num?)?.toInt() ?? 0,
      item: product == null ? null : Item.fromJson(product),
      query:
          json['query_display']?.toString() ?? json['query']?.toString() ?? '',
      targetPrice: (json['target_price'] as num?)?.toInt(),
      currentPrice: (json['current_price'] as num?)?.toInt(),
      enabled: json['enabled'] == true,
      triggered: json['triggered'] == true,
    );
  }

  String get title => item?.title ?? query;
  String get store => item?.store ?? 'поиск';
  int get price => currentPrice ?? item?.price ?? 0;
}
