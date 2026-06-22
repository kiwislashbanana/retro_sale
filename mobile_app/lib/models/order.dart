import 'item.dart';

class OrderLine {
  final Item item;
  final int quantity;
  final int subtotal;

  const OrderLine({
    required this.item,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) {
    return OrderLine(
      item: Item.fromJson(json['product'] as Map<String, dynamic>),
      quantity: (json['quantity'] as num).toInt(),
      subtotal: (json['subtotal'] as num).toInt(),
    );
  }
}

class CustomerOrder {
  final int id;
  final List<OrderLine> items;
  final int total;
  final String status;
  final DateTime? createdAt;

  const CustomerOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.status,
    required this.createdAt,
  });

  factory CustomerOrder.fromJson(Map<String, dynamic> json) {
    return CustomerOrder(
      id: (json['id'] as num?)?.toInt() ?? 0,
      items: (json['items'] as List<dynamic>? ?? [])
          .map((line) => OrderLine.fromJson(line as Map<String, dynamic>))
          .toList(),
      total: (json['total'] as num).toInt(),
      status: json['status'].toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}
