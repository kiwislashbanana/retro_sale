import 'package:url_launcher/url_launcher.dart';

import '../models/item.dart';

class StoreLinkService {
  static bool hasStoreLink(Item item) {
    final url = item.sourceUrl;
    return url != null && url.trim().isNotEmpty;
  }

  static Future<bool> openStorePage(Item item) async {
    final rawUrl = item.sourceUrl?.trim();
    if (rawUrl == null || rawUrl.isEmpty) return false;

    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !uri.hasScheme) return false;

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
