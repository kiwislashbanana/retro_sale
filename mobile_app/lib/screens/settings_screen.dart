import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../main.dart';
import '../services/localization_service.dart';
import '../generated/l10n.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final app = MyApp.of(context)!;
    final titleColor = Theme.of(context).colorScheme.onSurface;
    final languageNames = {
      LocalizationService.english: s.english,
      LocalizationService.russian: s.russian,
      LocalizationService.kazakh: s.kazakh,
    };

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            s.language,
            style: TextStyle(
              color: titleColor,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          ...LocalizationService.supportedLanguages.map((langCode) {
            final currentLocale = Localizations.localeOf(context).languageCode;
            final localeCode = LocalizationService.getLocale(
              langCode,
            ).languageCode;
            final isSelected = currentLocale == localeCode;

            return ListTile(
              title: Text(languageNames[langCode] ?? langCode),
              trailing: isSelected
                  ? const Icon(Icons.check, color: Colors.blue)
                  : null,
              selected: isSelected,
              onTap: () {
                final newLocale = LocalizationService.getLocale(langCode);
                MyApp.of(context)?.setLocale(newLocale);
              },
            );
          }),
          const SizedBox(height: 24),
          Text(
            s.preferences,
            style: TextStyle(
              color: titleColor,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.currency_exchange,
                color: AppTheme.primary,
              ),
              title: Text(
                'Валюта',
                style: TextStyle(
                  color: titleColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
              subtitle: const Text('Цены пересчитываются по актуальному курсу'),
              trailing: DropdownButton<String>(
                value: app.selectedCurrency,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'USD', child: Text('USD')),
                  DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                  DropdownMenuItem(value: 'KZT', child: Text('KZT')),
                  DropdownMenuItem(value: 'RUB', child: Text('RUB')),
                  DropdownMenuItem(value: 'JPY', child: Text('JPY')),
                  DropdownMenuItem(value: 'GBP', child: Text('GBP')),
                ],
                onChanged: (value) {
                  if (value != null) app.setCurrency(value);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SettingSwitch(
            icon: Icons.dark_mode_outlined,
            title: 'Темная тема',
            subtitle: 'Использовать темное оформление приложения',
            value: app.darkTheme,
            onChanged: app.setDarkTheme,
          ),
          _SettingSwitch(
            icon: Icons.price_check_outlined,
            title: s.priceDropAlerts,
            subtitle: s.priceDropAlertsBody,
            value: app.priceDropAlerts,
            onChanged: app.setPriceDropAlerts,
          ),
          _SettingSwitch(
            icon: Icons.verified_outlined,
            title: s.verifiedFirst,
            subtitle: s.verifiedFirstBody,
            value: app.verifiedFirst,
            onChanged: app.setVerifiedFirst,
          ),
          _SettingSwitch(
            icon: Icons.sports_esports_outlined,
            title: s.collectorXp,
            subtitle: s.collectorXpBody,
            value: app.collectorXp,
            onChanged: app.setCollectorXp,
          ),
        ],
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          secondary: Icon(icon, color: AppTheme.primary),
          title: Text(
            title,
            style: TextStyle(color: titleColor, fontWeight: FontWeight.w900),
          ),
          subtitle: Text(subtitle),
        ),
      ),
    );
  }
}
