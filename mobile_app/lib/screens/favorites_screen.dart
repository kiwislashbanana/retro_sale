import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../generated/l10n.dart';
import '../main.dart';
import '../models/item.dart';
import '../services/product_service.dart';
import 'detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  bool _loading = true;
  String? _error;
  List<Item> _favorites = [];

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
      final favorites = await ProductService.fetchFavorites();
      if (!mounted) return;
      setState(() => _favorites = favorites);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _remove(Item item) async {
    final s = S.of(context)!;
    try {
      await ProductService.removeFromFavorites(item.id);
      if (!mounted) return;
      setState(
        () => _favorites.removeWhere((favorite) => favorite.id == item.id),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.removedFromFavorites)));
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
      appBar: AppBar(title: Text(s.favorites)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            s.savedFinds,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.favoritesBody,
            style: const TextStyle(color: AppTheme.muted, height: 1.4),
          ),
          const SizedBox(height: 22),
          if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            _InlineError(message: _error!, onRetry: _load)
          else if (_favorites.isEmpty)
            Text(s.noFavorites)
          else
            ..._favorites.map(
              (item) =>
                  _FavoriteTile(item: item, onRemove: () => _remove(item)),
            ),
        ],
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  final Item item;
  final VoidCallback onRemove;

  const _FavoriteTile({required this.item, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final app = MyApp.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
            );
          },
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: const Icon(Icons.favorite, color: AppTheme.primary),
          title: Text(
            item.title,
            style: const TextStyle(
              color: AppTheme.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
          subtitle: Text('${item.store} - ${app.money(item.price)}'),
          trailing: IconButton(
            tooltip: s.removeFromFavorites,
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline),
          ),
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: Text(s.retry),
        ),
      ],
    );
  }
}
