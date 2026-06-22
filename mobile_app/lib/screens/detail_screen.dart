import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../generated/l10n.dart';
import '../main.dart';
import '../models/item.dart';
import '../models/product_offer.dart';
import '../services/product_service.dart';
import '../services/store_link_service.dart';
import '../utils/product_localizer.dart';

class DetailScreen extends StatelessWidget {
  final Item item;
  final ProductAnalysis? analysis;

  const DetailScreen({super.key, required this.item, this.analysis});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final app = MyApp.of(context)!;
    final deliveryDate = DateFormat(
      'dd.MM.yyyy',
    ).format(item.effectiveDeliveryDate);
    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Image.network(
              item.image,
              height: 280,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 280,
                color: const Color(0xFFEDE7F6),
                child: const Icon(
                  Icons.videogame_asset,
                  color: AppTheme.primary,
                  size: 72,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => _addToFavorites(context, s),
                icon: const Icon(Icons.favorite_border),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            app.money(item.price),
            style: const TextStyle(
              color: AppTheme.primary,
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (item.discountPercent > 0) ...[
            const SizedBox(height: 6),
            Text(
              'Раньше стоило ${app.money(item.oldPrice)}, сейчас дешевле на ${item.discountPercent}%',
              style: const TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 18),
          _DealCalculationCard(item: item, analysis: analysis),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.storefront_outlined,
                    label: s.store,
                    value: item.store,
                  ),
                  const Divider(height: 26),
                  _InfoRow(
                    icon: Icons.local_shipping_outlined,
                    label: s.delivery,
                    value: '${item.deliveryRangeText}, до $deliveryDate',
                  ),
                  const Divider(height: 26),
                  _InfoRow(
                    icon: Icons.shield_outlined,
                    label: s.condition,
                    value: ProductLocalizer.condition(context, item.condition),
                  ),
                  const Divider(height: 26),
                  _InfoRow(
                    icon: Icons.star_border,
                    label: s.rating,
                    value: item.rating.toStringAsFixed(1),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (analysis != null) ...[
            _OfferCheckCard(analysis: analysis!),
            const SizedBox(height: 18),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: item.tags.map((tag) {
              return Chip(
                label: Text(ProductLocalizer.tag(context, tag)),
                backgroundColor: const Color(0xFFEFF6FF),
                side: BorderSide.none,
                labelStyle: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.w800,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          if (StoreLinkService.hasStoreLink(item)) ...[
            OutlinedButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final opened = await StoreLinkService.openStorePage(item);
                if (!opened) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Не получилось открыть страницу магазина'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.open_in_new),
              label: Text('Открыть в ${item.store}'),
            ),
            const SizedBox(height: 12),
          ],
          ElevatedButton.icon(
            onPressed: () => _addToFavorites(context, s),
            icon: const Icon(Icons.favorite_border),
            label: Text(s.addToFavorites),
          ),
        ],
      ),
    );
  }

  Future<void> _addToFavorites(BuildContext context, S s) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ProductService.addToFavorites(item.id);
      messenger.showSnackBar(SnackBar(content: Text(s.addedToFavorites)));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

class _DealCalculationCard extends StatelessWidget {
  final Item item;
  final ProductAnalysis? analysis;

  const _DealCalculationCard({required this.item, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final app = MyApp.of(context)!;
    final currency = item.currency ?? 'USD';
    final listing = item.listingPrice ?? item.price.toDouble();
    final shipping = item.shippingPrice ?? 0;
    final total = item.totalPrice ?? listing + shipping;
    final deliveryDate = DateFormat(
      'dd.MM.yyyy',
    ).format(item.effectiveDeliveryDate);
    final deliveryRoute = [
      item.originCountry,
      item.deliveryCountry,
    ].where((value) => value != null && value.isNotEmpty).join(' → ');
    final risk = analysis == null
        ? 'не указан'
        : ProductLocalizer.tag(context, 'risk_${analysis!.riskLevel}');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.calculate_outlined, color: AppTheme.primary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Как рассчитан лучший вариант',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.sell_outlined,
              label: 'Цена товара',
              value: app.money(listing, from: currency),
            ),
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.local_shipping_outlined,
              label: 'Доставка',
              value: shipping <= 0
                  ? 'включена или не указана'
                  : app.money(shipping, from: currency),
            ),
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.price_check,
              label: 'Итоговая цена',
              value: app.money(total, from: currency),
            ),
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.event_available_outlined,
              label: 'Ожидаемая дата доставки',
              value: '${item.deliveryRangeText}, до $deliveryDate',
            ),
            if (deliveryRoute.isNotEmpty) ...[
              const Divider(height: 24),
              _InfoRow(
                icon: Icons.route_outlined,
                label: 'Маршрут доставки',
                value: deliveryRoute,
              ),
            ],
            if (item.deliveryMethod != null) ...[
              const Divider(height: 24),
              _InfoRow(
                icon: Icons.fact_check_outlined,
                label: 'Метод расчета',
                value: item.deliveryMethod!,
              ),
            ],
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.shield_outlined,
              label: 'Риск объявления',
              value: risk,
            ),
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.storefront_outlined,
              label: 'Источник',
              value: item.store,
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferCheckCard extends StatelessWidget {
  final ProductAnalysis analysis;

  const _OfferCheckCard({required this.analysis});

  String get _statusText {
    switch (analysis.status) {
      case 'working_console':
        return 'Похоже на полноценную рабочую консоль';
      case 'shell_only':
        return 'Не полноценная консоль';
      case 'damaged':
        return 'Есть признаки неисправности';
      case 'suspicious':
        return 'Нужно проверить внимательнее';
      default:
        return 'Предложение проверено';
    }
  }

  String get _riskText {
    switch (analysis.riskLevel) {
      case 'low':
        return 'низкий';
      case 'medium':
        return 'средний';
      case 'high':
        return 'высокий';
      default:
        return analysis.riskLevel;
    }
  }

  Color get _statusColor {
    switch (analysis.riskLevel) {
      case 'low':
        return const Color(0xFF15803D);
      case 'medium':
        return const Color(0xFFB45309);
      default:
        return const Color(0xFFB91C1C);
    }
  }

  @override
  Widget build(BuildContext context) {
    final confidence = (analysis.confidence * 100).clamp(0, 100).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.fact_check_outlined, color: _statusColor),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Проверка предложения',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _statusText,
              style: TextStyle(
                color: _statusColor,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Риск: $_riskText. Уверенность проверки: $confidence%.',
              style: const TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            _ImageCheckLine(analysis: analysis),
            if (analysis.finalComment.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                analysis.finalComment,
                style: const TextStyle(color: AppTheme.ink, height: 1.35),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImageCheckLine extends StatelessWidget {
  final ProductAnalysis analysis;

  const _ImageCheckLine({required this.analysis});

  String get _text {
    switch (analysis.imageStatus) {
      case 'working_console':
        return 'Фото похоже на полноценную консоль';
      case 'shell_only':
        return 'На фото возможны корпус или детали';
      case 'damaged':
        return 'На фото есть признаки повреждений';
      case 'suspicious':
        return 'Фото требует дополнительной проверки';
      default:
        return 'Фото пока не проверено';
    }
  }

  @override
  Widget build(BuildContext context) {
    final confidence = (analysis.imageConfidence * 100).clamp(0, 100).round();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.image_search_outlined,
          size: 18,
          color: AppTheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            confidence > 0 ? 'Проверка фото: $_text, $confidence%.' : _text,
            style: const TextStyle(
              color: AppTheme.muted,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}
