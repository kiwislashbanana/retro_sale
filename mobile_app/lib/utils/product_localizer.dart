import 'package:flutter/widgets.dart';

import '../generated/l10n.dart';

class ProductLocalizer {
  static final RegExp _brokenText = RegExp(r'[ÃÂÐÑ�]');

  static String category(BuildContext context, String value) {
    final s = S.of(context)!;
    return switch (value) {
      'Consoles' => s.categoryConsoles,
      'Handhelds' => s.categoryHandhelds,
      'Accessories' => s.categoryAccessories,
      'Mini systems' => s.categoryMiniSystems,
      _ => value,
    };
  }

  static String condition(BuildContext context, String value) {
    final s = S.of(context)!;
    return switch (value) {
      'Refurbished' => s.conditionRefurbished,
      'Used' => s.conditionUsed,
      'Collector' => s.conditionCollector,
      'New' => s.conditionNew,
      'Listed' => _byLocale(
        context,
        ru: 'В объявлении',
        kk: 'Хабарландыруда',
        en: 'Listed',
      ),
      _ => value,
    };
  }

  static String tag(BuildContext context, String value) {
    final s = S.of(context)!;
    final safeValue = _safeFallbackTag(context, value);
    return switch (value) {
      'Best deal' => s.tagBestDeal,
      'HDMI-ready' => s.tagHdmiReady,
      'Popular' => s.tagPopular,
      'Rare color' => s.tagRareColor,
      'Battery checked' => s.tagBatteryChecked,
      'Collector pick' => s.tagCollectorPick,
      'Low stock' => s.tagLowStock,
      'New shell' => s.tagNewShell,
      'Backlit' => s.tagBacklit,
      'Tested' => s.tagTested,
      'Fast ship' => s.tagFastShip,
      'Box included' => s.tagBoxIncluded,
      'Controller included' => s.tagControllerIncluded,
      'Gift-ready' => s.tagGiftReady,
      'working_console' => s.tagWorkingConsole,
      'Working console' => s.tagWorkingConsole,
      'shell_only' => s.tagShellOnly,
      'damaged' => s.tagDamaged,
      'suspicious' => s.tagSuspicious,
      'Accessory candidate' => _byLocale(
        context,
        ru: 'Похоже на аксессуар',
        kk: 'Аксессуар болуы мүмкін',
        en: 'Accessory candidate',
      ),
      'Demo source' => _byLocale(
        context,
        ru: 'Демонстрационный источник',
        kk: 'Демонстрациялық дереккөз',
        en: 'Demo source',
      ),
      'Japan' => _byLocale(context, ru: 'Япония', kk: 'Жапония', en: 'Japan'),
      'API' => _byLocale(
        context,
        ru: 'Данные магазина',
        kk: 'Дүкен деректері',
        en: 'Store data',
      ),
      'risk_low' => s.tagRiskLow,
      'risk_medium' => s.tagRiskMedium,
      'risk_high' => s.tagRiskHigh,
      _ => safeValue,
    };
  }

  static String _safeFallbackTag(BuildContext context, String value) {
    final cleaned = value
        .replaceAll('\uFFFD', ' ')
        .replaceAll(RegExp(r'[\u3040-\u30ff\u3400-\u9fff]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty || _brokenText.hasMatch(cleaned)) {
      return _byLocale(
        context,
        ru: 'Данные магазина',
        kk: 'Дүкен деректері',
        en: 'Store data',
      );
    }
    return cleaned;
  }

  static String _byLocale(
    BuildContext context, {
    required String ru,
    required String kk,
    required String en,
  }) {
    return switch (Localizations.localeOf(context).languageCode) {
      'ru' => ru,
      'kk' => kk,
      _ => en,
    };
  }
}
