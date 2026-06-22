import 'dart:convert';

class Item {
  static final RegExp _japaneseText = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');
  static final RegExp _mojibakeText = RegExp(r'[ÃÂÐÑ�]');

  final int id;
  final String title;
  final int price;
  final int oldPrice;
  final String store;
  final String image;
  final String category;
  final String condition;
  final double rating;
  final int deliveryDays;
  final int? deliveryMinDays;
  final int? deliveryMaxDays;
  final DateTime? deliveryDate;
  final String? deliveryCountry;
  final String? originCountry;
  final String? deliveryMethod;
  final bool verified;
  final List<String> tags;
  final String? sourceUrl;
  final double? listingPrice;
  final double? shippingPrice;
  final double? totalPrice;
  final String? currency;

  Item({
    required this.id,
    required this.title,
    required this.price,
    required this.oldPrice,
    required this.store,
    required this.image,
    required this.category,
    required this.condition,
    required this.rating,
    required this.deliveryDays,
    this.deliveryMinDays,
    this.deliveryMaxDays,
    this.deliveryDate,
    this.deliveryCountry,
    this.originCountry,
    this.deliveryMethod,
    required this.verified,
    required this.tags,
    this.sourceUrl,
    this.listingPrice,
    this.shippingPrice,
    this.totalPrice,
    this.currency,
  });

  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: (json['id'] as num).toInt(),
      title: _publicText(
        json['title'],
        fallback: '${json['store'] ?? 'Marketplace'} listing',
      ),
      price: (json['price'] as num).toInt(),
      oldPrice: (json['oldPrice'] as num).toInt(),
      store: json['store'].toString(),
      image: json['image'].toString(),
      category: json['category'].toString(),
      condition: json['condition'].toString(),
      rating: (json['rating'] as num).toDouble(),
      deliveryDays: (json['deliveryDays'] as num).toInt(),
      deliveryMinDays: (json['deliveryMinDays'] as num?)?.toInt(),
      deliveryMaxDays: (json['deliveryMaxDays'] as num?)?.toInt(),
      deliveryDate: _parseDeliveryDate(json),
      deliveryCountry: json['deliveryCountry']?.toString(),
      originCountry: json['originCountry']?.toString(),
      deliveryMethod: json['deliveryMethod']?.toString(),
      verified: json['verified'] == true,
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((tag) => _publicText(tag, fallback: ''))
          .where((tag) => tag.isNotEmpty)
          .toList(),
      sourceUrl: json['source_url']?.toString(),
      listingPrice: (json['listing_price'] as num?)?.toDouble(),
      shippingPrice: (json['shipping_price'] as num?)?.toDouble(),
      totalPrice: (json['total_price'] as num?)?.toDouble(),
      currency: json['currency']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'price': price,
      'oldPrice': oldPrice,
      'store': store,
      'image': image,
      'category': category,
      'condition': condition,
      'rating': rating,
      'deliveryDays': deliveryDays,
      'deliveryMinDays': deliveryMinDays,
      'deliveryMaxDays': deliveryMaxDays,
      'deliveryDate': deliveryDate?.toIso8601String(),
      'deliveryCountry': deliveryCountry,
      'originCountry': originCountry,
      'deliveryMethod': deliveryMethod,
      'verified': verified,
      'tags': tags,
      'source_url': sourceUrl,
      'listing_price': listingPrice,
      'shipping_price': shippingPrice,
      'total_price': totalPrice,
      'currency': currency,
    };
  }

  int get discountPercent {
    if (oldPrice <= price) return 0;
    return (((oldPrice - price) / oldPrice) * 100).round();
  }

  DateTime get effectiveDeliveryDate {
    return deliveryDate ?? DateTime.now().add(Duration(days: deliveryDays));
  }

  String get deliveryRangeText {
    final min = deliveryMinDays;
    final max = deliveryMaxDays ?? deliveryDays;
    if (min == null || min == max) return '$max дн.';
    return '$min-$max дн.';
  }

  static DateTime? _parseDeliveryDate(Map<String, dynamic> json) {
    final raw = json['deliveryDate'] ?? json['delivery_date'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString());
  }

  static String _publicText(dynamic value, {required String fallback}) {
    final raw = _repairText(value?.toString() ?? '');
    if (raw.isEmpty) return fallback;
    final cleaned = raw
        .replaceAll(_japaneseText, ' ')
        .replaceAll('\uFFFD', ' ')
        .replaceAll(RegExp(r'[\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length >= 4) return cleaned;
    return fallback;
  }

  static String _repairText(String value) {
    var current = value.trim();
    for (var i = 0; i < 2; i++) {
      if (!_mojibakeText.hasMatch(current)) break;
      try {
        final fixed = utf8.decode(latin1.encode(current), allowMalformed: true);
        if (fixed == current) break;
        current = fixed;
      } catch (_) {
        break;
      }
    }
    return current
        .replaceAll('\uFFFD', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
