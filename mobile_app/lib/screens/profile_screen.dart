import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../generated/l10n.dart';
import '../main.dart';
import '../services/product_service.dart';
import '../services/alert_watcher_service.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final email = AuthService.currentUserEmail ?? 'collector@retro.app';
    final name = AuthService.currentUserName;
    return Scaffold(
      appBar: AppBar(title: Text(s.profile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFE7DDFB)),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: AppGradients.hero,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (name == null || name.trim().isEmpty)
                            ? s.retroCollector
                            : name.trim(),
                        style: const TextStyle(
                          color: AppTheme.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.signedIn(email),
                        style: const TextStyle(color: AppTheme.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _ProfileDashboard(),
          const SizedBox(height: 16),
          _ProfileAction(
            icon: Icons.favorite_border,
            title: s.favorites,
            subtitle: s.savedListings,
            onTap: () => Navigator.pushNamed(context, '/favorites'),
          ),
          _ProfileAction(
            icon: Icons.notifications_none,
            title: s.alerts,
            subtitle: s.alertsSubtitle,
            onTap: () => Navigator.pushNamed(context, '/alerts'),
          ),
          _ProfileAction(
            icon: Icons.receipt_long_outlined,
            title: s.orders,
            subtitle: s.ordersSubtitle,
            onTap: () => Navigator.pushNamed(context, '/orders'),
          ),
          _ProfileAction(
            icon: Icons.settings_outlined,
            title: s.settings,
            subtitle: s.settingsSubtitle,
            onTap: () => Navigator.pushNamed(context, '/settings'),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () async {
              AlertWatcherService.stop();
              await AuthService.logout();
              if (!context.mounted) return;
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/login', (route) => false);
            },
            icon: const Icon(Icons.logout),
            label: Text(s.logout),
          ),
        ],
      ),
    );
  }
}

class _ProfileDashboard extends StatelessWidget {
  const _ProfileDashboard();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: ProductService.fetchDashboard(),
      builder: (context, snapshot) {
        final app = MyApp.of(context)!;
        final data = snapshot.data ?? const {};
        final bestOffer = data['best_offer'] as Map<String, dynamic>?;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE7DDFB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Сводка поиска',
                style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _DashboardMetric(
                    icon: Icons.favorite_border,
                    value: '${data['favorite_count'] ?? 0}',
                    label: 'Избранное',
                  ),
                  const SizedBox(width: 8),
                  _DashboardMetric(
                    icon: Icons.notifications_none,
                    value: '${data['active_alert_count'] ?? 0}',
                    label: 'Отслеживание',
                  ),
                  const SizedBox(width: 8),
                  _DashboardMetric(
                    icon: Icons.manage_search,
                    value: '${data['search_count'] ?? 0}',
                    label: 'Поиски',
                  ),
                ],
              ),
              if (snapshot.connectionState == ConnectionState.waiting) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(minHeight: 3),
              ],
              if (bestOffer != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Лучшая цена в базе: ${bestOffer['title']} - ${app.money((bestOffer['price'] as num?) ?? 0)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DashboardMetric extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _DashboardMetric({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F5FF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.primary, size: 18),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: AppTheme.ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 8,
          ),
          leading: Icon(icon, color: AppTheme.primary),
          title: Text(
            title,
            style: const TextStyle(
              color: AppTheme.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
        ),
      ),
    );
  }
}
