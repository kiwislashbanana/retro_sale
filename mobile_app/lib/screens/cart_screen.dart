import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../generated/l10n.dart';
import '../main.dart';
import '../services/product_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _loading = true;
  bool _checkingOut = false;
  String? _error;
  List<CartLine> _lines = [];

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
      final lines = await ProductService.fetchCart();
      if (!mounted) return;
      setState(() => _lines = lines);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _remove(CartLine line) async {
    try {
      await ProductService.removeFromCart(line.item.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _checkout() async {
    final s = S.of(context)!;
    setState(() => _checkingOut = true);
    try {
      await ProductService.checkoutCart();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.orderPlaced)));
      Navigator.pushReplacementNamed(context, '/orders');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
      setState(() => _checkingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final app = MyApp.of(context)!;
    final total = _lines.fold<int>(0, (sum, line) => sum + line.subtotal);
    return Scaffold(
      appBar: AppBar(title: Text(s.cart)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _RequestError(message: _error!, onRetry: _load)
          : _lines.isEmpty
          ? const _EmptyCart()
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                ..._lines.map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.shopping_bag_outlined,
                          color: AppTheme.primary,
                        ),
                        title: Text(
                          line.item.title,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        subtitle: Text(
                          '${s.quantity(line.quantity)} - ${line.item.store}',
                        ),
                        trailing: IconButton(
                          tooltip: s.removeFromCart,
                          onPressed: () => _remove(line),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Итого: ${app.money(total)}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _checkingOut ? null : _checkout,
                  icon: _checkingOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.receipt_long_outlined),
                  label: Text(s.checkout),
                ),
              ],
            ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              color: const Color(0xFFF0E7FF),
              borderRadius: BorderRadius.circular(32),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: AppTheme.primary,
              size: 48,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            s.yourCartEmpty,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.emptyCartBody,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, height: 1.4),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.search),
            label: Text(s.browseFinds),
          ),
        ],
      ),
    );
  }
}

class _RequestError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RequestError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppTheme.primary,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(s.retry),
            ),
          ],
        ),
      ),
    );
  }
}
