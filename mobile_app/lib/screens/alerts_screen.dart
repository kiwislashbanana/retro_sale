import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../generated/l10n.dart';
import '../main.dart';
import '../models/deal_alert.dart';
import '../services/currency_service.dart';
import '../services/notification_service.dart';
import '../services/product_service.dart';
import 'detail_screen.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  bool _loading = true;
  String? _error;
  List<DealAlert> _alerts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final alerts = await ProductService.fetchAlerts();
      for (final alert in alerts.where((alert) => alert.triggered)) {
        await NotificationService.showPriceDrop(alert);
      }
      if (!mounted) return;
      setState(() => _alerts = alerts);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showCreateDialog() async {
    final result = await showDialog<({String query, int? targetPrice})>(
      context: context,
      builder: (_) => const _CreateAlertDialog(),
    );

    if (result == null || !mounted) return;

    try {
      final app = MyApp.of(context)!;
      final targetPriceUsd = result.targetPrice == null
          ? null
          : CurrencyService.convert(
              amount: result.targetPrice!.toDouble(),
              from: app.selectedCurrency,
              to: 'USD',
              usdRates: app.exchangeRates,
            ).round();
      final alert = await ProductService.saveAlert(
        result.query,
        targetPrice: targetPriceUsd,
      );
      await NotificationService.resetForAlert(alert.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Будем следить за ценой')));
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _toggle(DealAlert alert, bool enabled) async {
    try {
      await ProductService.setAlertEnabled(alert, enabled);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _remove(DealAlert alert) async {
    try {
      await ProductService.removeAlert(alert.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.alerts)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const Text(
              'Отслеживание цены',
              style: TextStyle(
                color: AppTheme.ink,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Введите модель консоли, а приложение будет обновлять найденные предложения и сообщит, когда лучшая цена станет ниже.',
              style: TextStyle(color: AppTheme.muted, height: 1.4),
            ),
            const SizedBox(height: 20),
            if (_loading)
              const LinearProgressIndicator()
            else if (_error != null)
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(s.retry),
              )
            else if (_alerts.isEmpty)
              const Text('Пока нет отслеживаемых запросов.')
            else
              ..._alerts.map(
                (alert) => _AlertTile(
                  alert: alert,
                  onToggle: (value) => _toggle(alert, value),
                  onRemove: () => _remove(alert),
                ),
              ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _showCreateDialog,
              icon: const Icon(Icons.add_alert_outlined),
              label: const Text('Следить за консолью'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateAlertDialog extends StatefulWidget {
  const _CreateAlertDialog();

  @override
  State<_CreateAlertDialog> createState() => _CreateAlertDialogState();
}

class _CreateAlertDialogState extends State<_CreateAlertDialog> {
  late final TextEditingController _queryController;
  late final TextEditingController _targetController;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController();
    _targetController = TextEditingController();
  }

  @override
  void dispose() {
    _queryController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _submit() {
    final query = _queryController.text.trim();
    if (query.isEmpty) return;
    Navigator.of(
      context,
    ).pop((query: query, targetPrice: int.tryParse(_targetController.text)));
  }

  @override
  Widget build(BuildContext context) {
    final currency = MyApp.of(context)?.selectedCurrency ?? 'USD';
    return AlertDialog(
      title: const Text('Добавить отслеживание'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _queryController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Название консоли',
              hintText: 'Например: PSP 3000 или PlayStation 2 Slim',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _targetController,
            keyboardType: TextInputType.number,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              prefixText: '$currency ',
              labelText: 'Цена, если есть конкретный предел',
              prefixIcon: const Icon(Icons.price_check),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }
}

class _AlertTile extends StatelessWidget {
  final DealAlert alert;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRemove;

  const _AlertTile({
    required this.alert,
    required this.onToggle,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final item = alert.item;
    final app = MyApp.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: item == null
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
                ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AlertImage(alert: alert),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              alert.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.ink,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Icon(
                            alert.triggered
                                ? Icons.notifications_active
                                : Icons.notifications_none_outlined,
                            color: alert.triggered
                                ? const Color(0xFF15803D)
                                : AppTheme.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        alert.query.isEmpty
                            ? alert.store
                            : 'Запрос: ${alert.query}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _AlertBadge(
                            text: alert.triggered
                                ? 'Цена стала ниже'
                                : 'Следим за лучшей ценой',
                            color: alert.triggered
                                ? const Color(0xFF15803D)
                                : AppTheme.primary,
                          ),
                          if (alert.targetPrice != null)
                            _AlertBadge(
                              text: 'До ${app.money(alert.targetPrice!)}',
                              color: const Color(0xFFB45309),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            alert.price > 0
                                ? app.money(alert.price)
                                : 'Ждем данные',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Spacer(),
                          Switch(value: alert.enabled, onChanged: onToggle),
                          IconButton(
                            tooltip: 'Удалить',
                            onPressed: onRemove,
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertImage extends StatelessWidget {
  final DealAlert alert;

  const _AlertImage({required this.alert});

  @override
  Widget build(BuildContext context) {
    final image = alert.item?.image;
    if (image == null || image.isEmpty) {
      return Container(
        width: 86,
        height: 96,
        decoration: BoxDecoration(
          color: const Color(0xFFEDE7F6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.manage_search, color: AppTheme.primary),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.network(
        image,
        width: 86,
        height: 96,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 86,
          height: 96,
          color: const Color(0xFFEDE7F6),
          child: const Icon(Icons.videogame_asset, color: AppTheme.primary),
        ),
      ),
    );
  }
}

class _AlertBadge extends StatelessWidget {
  final String text;
  final Color color;

  const _AlertBadge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
