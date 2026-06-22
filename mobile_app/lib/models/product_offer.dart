import 'dart:convert';

import 'item.dart';

class ProductAnalysis {
  static final RegExp _mojibakeText = RegExp(r'[ÃÂÐÑ�]');
  static final RegExp _japaneseText = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');

  final String status;
  final String riskLevel;
  final double confidence;
  final String finalComment;
  final String imageStatus;
  final double imageConfidence;
  final String imageComment;

  const ProductAnalysis({
    required this.status,
    required this.riskLevel,
    required this.confidence,
    required this.finalComment,
    required this.imageStatus,
    required this.imageConfidence,
    required this.imageComment,
  });

  factory ProductAnalysis.fromJson(Map<String, dynamic> json) {
    final imageAnalysis =
        (json['image_analysis'] as Map<String, dynamic>?) ?? const {};
    final status = json['status']?.toString() ?? 'working_console';
    final finalComment = _publicText(json['final_comment']);
    return ProductAnalysis(
      status: status,
      riskLevel: json['risk_level']?.toString() ?? 'low',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      finalComment: finalComment.isEmpty
          ? _defaultFinalComment(status)
          : finalComment,
      imageStatus: imageAnalysis['image_status']?.toString() ?? 'not_checked',
      imageConfidence:
          (imageAnalysis['image_confidence'] as num?)?.toDouble() ?? 0,
      imageComment: _publicText(imageAnalysis['image_comment']),
    );
  }

  static String _publicText(dynamic value) {
    var current = value?.toString().trim() ?? '';
    if (current.isEmpty) return '';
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
    current = current
        .replaceAll('\uFFFD', ' ')
        .replaceAll(_japaneseText, ' ')
        .replaceAll(RegExp(r'[\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (_mojibakeText.hasMatch(current)) return '';
    return current;
  }

  static String _defaultFinalComment(String status) {
    switch (status) {
      case 'working_console':
        return 'Товар выглядит как полноценная рабочая консоль. Риск покупки низкий.';
      case 'shell_only':
        return 'Похоже, продается аксессуар, корпус или отдельная деталь, а не полноценная консоль.';
      case 'damaged':
        return 'В объявлении есть признаки неисправности или повреждения. Риск покупки высокий.';
      case 'suspicious':
        return 'В объявлении недостаточно данных о состоянии товара. Требуется дополнительная проверка.';
      default:
        return 'Предложение проверено по описанию, фото и признакам объявления.';
    }
  }
}

class ProductOffer {
  final Item item;
  final String marketplace;
  final int price;
  final bool isCheapest;
  final ProductAnalysis analysis;

  const ProductOffer({
    required this.item,
    required this.marketplace,
    required this.price,
    required this.isCheapest,
    required this.analysis,
  });

  factory ProductOffer.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>;
    return ProductOffer(
      item: Item.fromJson(product),
      marketplace:
          json['marketplace']?.toString() ?? product['store'].toString(),
      price:
          (json['price'] as num?)?.toInt() ?? (product['price'] as num).toInt(),
      isCheapest: json['is_cheapest'] == true,
      analysis: ProductAnalysis.fromJson(
        (json['analysis'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class ProductComparison {
  final String query;
  final List<ProductOffer> offers;
  final ProductOffer? cheapest;
  final Map<String, String> marketplaceErrors;

  const ProductComparison({
    required this.query,
    required this.offers,
    required this.cheapest,
    required this.marketplaceErrors,
  });

  factory ProductComparison.fromJson(Map<String, dynamic> json) {
    final offers = (json['offers'] as List<dynamic>? ?? [])
        .map((offer) => ProductOffer.fromJson(offer as Map<String, dynamic>))
        .toList();
    final cheapestJson = json['cheapest'] as Map<String, dynamic>?;
    return ProductComparison(
      query: json['query']?.toString() ?? '',
      offers: offers,
      cheapest: cheapestJson == null
          ? null
          : ProductOffer.fromJson(cheapestJson),
      marketplaceErrors:
          (json['marketplace_errors'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, value.toString()),
          ) ??
          const {},
    );
  }
}
