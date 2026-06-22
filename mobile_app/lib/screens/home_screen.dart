import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_theme.dart';
import '../models/item.dart';
import '../models/product_offer.dart';
import '../services/product_service.dart';
import '../generated/l10n.dart';
import '../main.dart';
import '../utils/product_localizer.dart';
import 'detail_screen.dart';

enum _SortMode { recommended, priceLow, rating, delivery }

enum _ProductFilter { working, all, parts }

extension _ProductFilterPayload on _ProductFilter {
  String get apiValue {
    switch (this) {
      case _ProductFilter.working:
        return 'working';
      case _ProductFilter.all:
        return 'all';
      case _ProductFilter.parts:
        return 'parts';
    }
  }

  String get label {
    switch (this) {
      case _ProductFilter.working:
        return 'Консоли';
      case _ProductFilter.all:
        return 'Все';
      case _ProductFilter.parts:
        return 'Запчасти';
    }
  }
}

Future<void> _openItemTarget(
  BuildContext context,
  Item item, {
  ProductAnalysis? analysis,
}) async {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DetailScreen(item: item, analysis: analysis),
    ),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';
  _SortMode _sortMode = _SortMode.recommended;
  _ProductFilter _productFilter = _ProductFilter.working;
  bool _verifiedOnly = false;
  bool _isLoading = true;
  bool _isComparing = false;
  bool _usingDemoData = false;
  bool _settingsApplied = false;
  bool _preferVerifiedFirst = false;
  String? _compareError;
  ProductComparison? _comparison;
  List<Item> _items = [];
  List<String> _searchHistory = [];

  // ignore: unused_element
  List<String> get _categories {
    return ['All', ..._items.map((item) => item.category).toSet()];
  }

  bool _itemMatchesProductFilter(Item item) {
    final title = item.title.toLowerCase();
    final category = item.category.toLowerCase();
    final condition = item.condition.toLowerCase();
    final tags = item.tags.map((tag) => tag.toLowerCase()).toSet();
    final accessoryTitleHints = [
      'accessory',
      'accessories',
      'shell',
      'housing',
      'cover',
      'case only',
      'faceplate',
      'screen lens',
      'lcd screen',
      'battery cover',
      'button set',
      'screw set',
      'cartridge',
      'game card',
      'game disc',
      'disc only',
      'controller only',
      'charger',
      'cable',
      'adapter',
      'converter',
      'memory card',
      'memory stick',
      'for psp',
      'for nintendo',
      'no console',
      'console not included',
      'корпус',
      'крышка',
      'панель',
      'экран',
      'стекло',
      'картридж',
      'диск',
      'игра',
      'зарядка',
      'кабель',
      'чехол',
      'аксессуар',
    ];
    final isPartsOrAccessory =
        accessoryTitleHints.any(title.contains) ||
        tags.any(
          (tag) =>
              tag.contains('accessory') ||
              tag.contains('shell_only') ||
              tag.contains('damaged') ||
              tag.contains('suspicious') ||
              tag.contains('parts') ||
              tag.contains('repair'),
        ) ||
        category.contains('accessor') ||
        category.contains('parts') ||
        category.contains('repair') ||
        condition.contains('parts') ||
        condition.contains('repair');

    switch (_productFilter) {
      case _ProductFilter.working:
        return !isPartsOrAccessory &&
            (tags.contains('working_console') ||
                category.contains('console') ||
                category.contains('handheld') ||
                title.contains('console'));
      case _ProductFilter.all:
        return true;
      case _ProductFilter.parts:
        return isPartsOrAccessory;
    }
  }

  List<Item> get _filteredItems {
    final normalizedQuery = _query.trim().toLowerCase();
    var items = _items.where((item) {
      final matchesQuery =
          normalizedQuery.isEmpty ||
          item.title.toLowerCase().contains(normalizedQuery) ||
          item.store.toLowerCase().contains(normalizedQuery) ||
          item.tags.any((tag) => tag.toLowerCase().contains(normalizedQuery));
      final matchesCategory =
          _selectedCategory == 'All' || item.category == _selectedCategory;
      final matchesVerified = !_verifiedOnly || item.verified;
      return matchesQuery &&
          matchesCategory &&
          matchesVerified &&
          _itemMatchesProductFilter(item);
    }).toList();

    switch (_sortMode) {
      case _SortMode.priceLow:
        items.sort((a, b) => a.price.compareTo(b.price));
        break;
      case _SortMode.rating:
        items.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case _SortMode.delivery:
        items.sort((a, b) => a.deliveryDays.compareTo(b.deliveryDays));
        break;
      case _SortMode.recommended:
        items.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
        break;
    }

    if (_preferVerifiedFirst) {
      items.sort((a, b) {
        if (a.verified == b.verified) return 0;
        return a.verified ? -1 : 1;
      });
    }

    return items;
  }

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _loadSearchHistory();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_settingsApplied) {
      _preferVerifiedFirst = MyApp.of(context)?.verifiedFirst ?? false;
      _settingsApplied = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await ProductService.fetchProducts();
      if (!mounted) return;
      setState(() {
        _items = products;
        _isLoading = false;
        _usingDemoData = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items = [];
        _isLoading = false;
        _usingDemoData = true;
      });
    }
  }

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _searchHistory = prefs.getStringList('search_history') ?? [];
    });
  }

  Future<void> _saveSearchQuery(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return;

    final updated = [
      normalized,
      ..._searchHistory.where(
        (item) => item.toLowerCase() != normalized.toLowerCase(),
      ),
    ].take(8).toList();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('search_history', updated);
    if (!mounted) return;
    setState(() => _searchHistory = updated);
  }

  Future<void> _clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('search_history');
    if (!mounted) return;
    setState(() => _searchHistory = []);
  }

  Future<void> _runComparison() async {
    final query = _query.trim();
    if (query.isEmpty) {
      setState(() {
        _comparison = null;
        _compareError = null;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    await _saveSearchQuery(query);
    setState(() {
      _isComparing = true;
      _compareError = null;
    });

    try {
      final comparison = await ProductService.compareProducts(
        query,
        productFilter: _productFilter.apiValue,
      );
      if (!mounted) return;
      setState(() {
        _comparison = comparison;
        _isComparing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _comparison = null;
        _compareError = error.toString();
        _isComparing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final items = _filteredItems;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.appTitle),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/favorites'),
            icon: const Icon(Icons.favorite_border),
            tooltip: s.favorites,
          ),
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/profile'),
            icon: const Icon(Icons.person_outline),
            tooltip: s.profile,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (_usingDemoData) ...[
            _ApiStatusBanner(
              isDemoData: _usingDemoData,
              onRefresh: () {
                setState(() => _isLoading = true);
                _loadProducts();
              },
            ),
            const SizedBox(height: 16),
          ],
          _SearchField(
            controller: _searchController,
            isBusy: _isComparing,
            onChanged: (value) => setState(() => _query = value),
            onSubmitted: (_) => _runComparison(),
            onCompare: _runComparison,
            history: _searchHistory,
            onHistorySelected: (value) {
              _searchController.text = value;
              setState(() => _query = value);
              _runComparison();
            },
            onClearHistory: _clearSearchHistory,
            onClear: () {
              _searchController.clear();
              setState(() {
                _query = '';
                _comparison = null;
                _compareError = null;
              });
            },
          ),
          const SizedBox(height: 14),
          _ProductTypeFilter(
            selected: _productFilter,
            onSelected: (filter) {
              setState(() => _productFilter = filter);
              if (_query.trim().isNotEmpty) {
                _runComparison();
              }
            },
          ),
          const SizedBox(height: 14),
          if (_isLoading || _isComparing) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 16),
          ],
          if (_compareError != null) ...[
            _ErrorPanel(message: _compareError!, onRetry: _runComparison),
            const SizedBox(height: 12),
          ],
          if (_comparison != null)
            _ComparisonResults(comparison: _comparison!)
          else ...[
            _SectionHeader(
              title: s.foundForYou,
              subtitle: s.activeListings(items.length),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              _EmptyResults(onReset: _resetFilters)
            else
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ItemCard(item: item),
                ),
              ),
          ],
          const SizedBox(height: 8),
          _QuickActions(showAlerts: MyApp.of(context)?.priceDropAlerts ?? true),
        ],
      ),
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = 'All';
      _verifiedOnly = false;
      _sortMode = _SortMode.recommended;
      _productFilter = _ProductFilter.working;
    });
  }
}

// ignore: unused_element
class _HeroPanel extends StatelessWidget {
  final Item bestDeal;
  final int dealCount;

  const _HeroPanel({required this.bestDeal, required this.dealCount});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              s.collectorDashboard,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.homeHeroTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.bestDiscount(bestDeal.title, bestDeal.discountPercent),
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeroMetric(
                icon: Icons.local_fire_department_outlined,
                value: '$dealCount',
                label: s.deals,
              ),
              const SizedBox(width: 10),
              _HeroMetric(
                icon: Icons.workspace_premium_outlined,
                value: '420',
                label: s.xp,
              ),
              const SizedBox(width: 10),
              _HeroMetric(
                icon: Icons.bolt_outlined,
                value: '5',
                label: s.streak,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApiStatusBanner extends StatelessWidget {
  final bool isDemoData;
  final VoidCallback onRefresh;

  const _ApiStatusBanner({required this.isDemoData, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final color = isDemoData
        ? const Color(0xFFB45309)
        : const Color(0xFF15803D);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            isDemoData ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isDemoData ? s.demoData : s.liveData,
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ),
          if (isDemoData)
            IconButton(
              onPressed: onRefresh,
              visualDensity: VisualDensity.compact,
              tooltip: s.refresh,
              icon: const Icon(Icons.refresh),
              color: color,
            ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _HeroMetric({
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
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onCompare;
  final VoidCallback onClear;
  final List<String> history;
  final ValueChanged<String> onHistorySelected;
  final VoidCallback onClearHistory;
  final bool isBusy;

  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onCompare,
    required this.onClear,
    required this.history,
    required this.onHistorySelected,
    required this.onClearHistory,
    required this.isBusy,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Введите модель консоли. Приложение сравнит предложения из разных магазинов и покажет самые выгодные варианты.',
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: s.searchHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    onPressed: onClear,
                    icon: const Icon(Icons.close),
                    tooltip: s.close,
                  ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: isBusy ? null : onCompare,
          icon: Icon(isBusy ? Icons.hourglass_top : Icons.compare_arrows),
          label: Text(isBusy ? s.loading : s.compareButton),
        ),
        if (history.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Недавние запросы',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: onClearHistory,
                child: const Text('Очистить'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: history.map((query) {
              return ActionChip(
                avatar: const Icon(Icons.history, size: 16),
                label: Text(query, overflow: TextOverflow.ellipsis),
                onPressed: () => onHistorySelected(query),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}

// ignore: unused_element
class _MarketplaceGuide extends StatelessWidget {
  const _MarketplaceGuide();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7DDFB)),
      ),
      child: Row(
        children: const [
          _MarketplaceStep(icon: Icons.search, label: '1. Запрос'),
          SizedBox(width: 8),
          _MarketplaceStep(
            icon: Icons.storefront,
            label: '2. eBay, Rakuten, RetroStock',
          ),
          SizedBox(width: 8),
          _MarketplaceStep(
            icon: Icons.price_check,
            label: '3. Показываем лучшую цену',
          ),
        ],
      ),
    );
  }
}

class _ProductTypeFilter extends StatelessWidget {
  final _ProductFilter selected;
  final ValueChanged<_ProductFilter> onSelected;

  const _ProductTypeFilter({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<_ProductFilter>(
      segments: _ProductFilter.values.map((filter) {
        return ButtonSegment<_ProductFilter>(
          value: filter,
          label: Text(filter.label),
          icon: Icon(switch (filter) {
            _ProductFilter.working => Icons.videogame_asset_outlined,
            _ProductFilter.all => Icons.extension_outlined,
            _ProductFilter.parts => Icons.build_outlined,
          }),
        );
      }).toList(),
      selected: {selected},
      onSelectionChanged: (values) => onSelected(values.first),
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
    );
  }
}

class _MarketplaceStep extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MarketplaceStep({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.primary, size: 20),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonResults extends StatelessWidget {
  final ProductComparison comparison;

  const _ComparisonResults({required this.comparison});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    if (comparison.offers.isEmpty) {
      return const _NoMarketplaceOffers();
    }

    final cheapest = comparison.cheapest ?? comparison.offers.first;
    final stores = _bestOfferByMarketplace(comparison.offers);
    final marketplaceTabs = ['eBay', 'Rakuten', 'RetroStock'];
    final tabs = <_ComparisonTab>[
      _ComparisonTab('Все', comparison.offers),
      _ComparisonTab('Самые дешевые', stores.values.toList()),
      ...marketplaceTabs.map(
        (store) => _ComparisonTab(
          store,
          comparison.offers.where((offer) {
            return offer.item.store == store || offer.marketplace == store;
          }).toList(),
        ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: s.cheapestOffer,
          subtitle: s.offersFoundFor(
            comparison.query,
            comparison.offers.length,
          ),
        ),
        const SizedBox(height: 12),
        if (comparison.marketplaceErrors.isNotEmpty) ...[
          _MarketplaceErrorsPanel(errors: comparison.marketplaceErrors),
          const SizedBox(height: 12),
        ],
        _MarketplaceOverview(
          offers: comparison.offers,
          bestByStore: stores,
          cheapest: cheapest,
        ),
        const SizedBox(height: 12),
        _OfferCard(offer: cheapest, highlight: true),
        const SizedBox(height: 20),
        DefaultTabController(
          length: tabs.length,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                title: 'Результаты по источникам',
                subtitle: s.activeListings(comparison.offers.length),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE7DDFB)),
                ),
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppTheme.primary,
                  unselectedLabelColor: AppTheme.muted,
                  indicatorColor: AppTheme.primary,
                  tabs: tabs
                      .map(
                        (tab) =>
                            Tab(text: '${tab.label} (${tab.offers.length})'),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: _tabHeight(tabs),
                child: TabBarView(
                  children: tabs.map((tab) {
                    if (tab.offers.isEmpty) {
                      return _EmptySourceTab(source: tab.label);
                    }
                    return ListView(
                      physics: const NeverScrollableScrollPhysics(),
                      children: tab.offers.map((offer) {
                        final compact = tab.label == 'Самые дешевые';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _OfferCard(offer: offer, compact: compact),
                        );
                      }).toList(),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Map<String, ProductOffer> _bestOfferByMarketplace(List<ProductOffer> offers) {
    final grouped = <String, ProductOffer>{};
    for (final offer in offers) {
      final current = grouped[offer.marketplace];
      if (current == null || offer.price < current.price) {
        grouped[offer.marketplace] = offer;
      }
    }
    return grouped;
  }

  double _tabHeight(List<_ComparisonTab> tabs) {
    final longest = tabs.fold<int>(
      1,
      (current, tab) =>
          tab.offers.length > current ? tab.offers.length : current,
    );
    return (longest * 160).clamp(180, 1200).toDouble();
  }
}

class _ComparisonTab {
  final String label;
  final List<ProductOffer> offers;

  const _ComparisonTab(this.label, this.offers);
}

class _EmptySourceTab extends StatelessWidget {
  final String source;

  const _EmptySourceTab({required this.source});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7DDFB)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppTheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$source пока не вернул подходящих предложений. Остальные источники уже показаны.',
              style: const TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketplaceOverview extends StatelessWidget {
  final List<ProductOffer> offers;
  final Map<String, ProductOffer> bestByStore;
  final ProductOffer cheapest;

  const _MarketplaceOverview({
    required this.offers,
    required this.bestByStore,
    required this.cheapest,
  });

  @override
  Widget build(BuildContext context) {
    final app = MyApp.of(context)!;
    final prices = offers.map((offer) => offer.price).toList()..sort();
    final highest = prices.isEmpty ? cheapest.price : prices.last;
    final saving = (highest - cheapest.price).clamp(0, highest);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7DDFB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SummaryMetric(
                icon: Icons.storefront,
                label: 'Источников',
                value: '${bestByStore.length}',
              ),
              const SizedBox(width: 8),
              _SummaryMetric(
                icon: Icons.sell_outlined,
                label: 'Предложений',
                value: '${offers.length}',
              ),
              const SizedBox(width: 8),
              _SummaryMetric(
                icon: Icons.savings_outlined,
                label: 'Разница',
                value: app.money(saving),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: bestByStore.entries.map((entry) {
              final offer = entry.value;
              final isBest = offer.item.id == cheapest.item.id;
              return _StoreChip(
                store: entry.key,
                price: offer.price,
                isBest: isBest,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F5FF),
          borderRadius: BorderRadius.circular(14),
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
                fontWeight: FontWeight.w900,
                fontSize: 16,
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

class _StoreChip extends StatelessWidget {
  final String store;
  final int price;
  final bool isBest;

  const _StoreChip({
    required this.store,
    required this.price,
    required this.isBest,
  });

  @override
  Widget build(BuildContext context) {
    final app = MyApp.of(context)!;
    final color = isBest ? const Color(0xFF15803D) : AppTheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isBest ? Icons.workspace_premium_outlined : Icons.store_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            '$store: ${app.money(price)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketplaceErrorsPanel extends StatelessWidget {
  final Map<String, String> errors;

  const _MarketplaceErrorsPanel({required this.errors});

  @override
  Widget build(BuildContext context) {
    final sources = errors.keys.map(_marketplaceLabel).join(', ');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFB45309), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Часть источников пока недоступна: $sources. Остальные предложения уже показаны.',
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _marketplaceLabel(String source) {
    switch (source) {
      case 'ebay':
        return 'eBay';
      case 'rakuten':
        return 'Rakuten';
      case 'retrostock':
        return 'RetroStock';
      case 'yahoo_japan':
        return 'Yahoo! JAPAN';
      case 'etsy':
        return 'Etsy';
      default:
        return source;
    }
  }
}

class _OfferCard extends StatelessWidget {
  final ProductOffer offer;
  final bool highlight;
  final bool compact;

  const _OfferCard({
    required this.offer,
    this.highlight = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final app = MyApp.of(context)!;
    final riskTag = 'risk_${offer.analysis.riskLevel}';
    return Card(
      color: highlight ? const Color(0xFFFFF8DF) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () =>
            _openItemTarget(context, offer.item, analysis: offer.analysis),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!compact) ...[
                _ItemImage(item: offer.item),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            offer.item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (offer.isCheapest || highlight)
                          _StatusPill(
                            text: s.cheapest,
                            color: const Color(0xFF15803D),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${offer.item.store} - ${ProductLocalizer.condition(context, offer.item.condition)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _StatusPill(
                          text: ProductLocalizer.tag(
                            context,
                            offer.analysis.status,
                          ),
                          color: AppTheme.primary,
                        ),
                        _StatusPill(
                          text: ProductLocalizer.tag(context, riskTag),
                          color: const Color(0xFFB45309),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          app.money(offer.price),
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.marketplace,
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.verified_user_outlined,
                          color: AppTheme.accent,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          s.analyzedByMl,
                          style: const TextStyle(
                            color: AppTheme.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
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
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  final Color color;

  const _StatusPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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

class _NoMarketplaceOffers extends StatelessWidget {
  const _NoMarketplaceOffers();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DDFB)),
      ),
      child: Column(
        children: [
          const Icon(Icons.manage_search, color: AppTheme.primary, size: 48),
          const SizedBox(height: 12),
          Text(
            s.noMarketplaceOffers,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.noMarketplaceOffersBody,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorPanel({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFB91C1C)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFB91C1C),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(s.retry)),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _CategoryFilter extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelected;

  const _CategoryFilter({
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = category == selectedCategory;
          return ChoiceChip(
            label: Text(
              category == 'All'
                  ? s.all
                  : ProductLocalizer.category(context, category),
            ),
            selected: selected,
            onSelected: (_) => onSelected(category),
            selectedColor: const Color(0xFFFFE8A3),
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: selected ? AppTheme.ink : AppTheme.muted,
              fontWeight: FontWeight.w800,
            ),
            side: BorderSide(
              color: selected ? AppTheme.accent : const Color(0xFFE7DDFB),
            ),
          );
        },
      ),
    );
  }
}

// ignore: unused_element
class _FilterToolbar extends StatelessWidget {
  final _SortMode sortMode;
  final bool verifiedOnly;
  final ValueChanged<_SortMode> onSortChanged;
  final ValueChanged<bool> onVerifiedChanged;

  const _FilterToolbar({
    required this.sortMode,
    required this.verifiedOnly,
    required this.onSortChanged,
    required this.onVerifiedChanged,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<_SortMode>(
            initialValue: sortMode,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.tune),
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
            ),
            items: [
              DropdownMenuItem(
                value: _SortMode.recommended,
                child: Text(s.recommended),
              ),
              DropdownMenuItem(
                value: _SortMode.priceLow,
                child: Text(s.lowestPrice),
              ),
              DropdownMenuItem(
                value: _SortMode.rating,
                child: Text(s.topRating),
              ),
              DropdownMenuItem(
                value: _SortMode.delivery,
                child: Text(s.fastDelivery),
              ),
            ],
            onChanged: (mode) {
              if (mode != null) onSortChanged(mode);
            },
          ),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: s.verifiedOnly,
          child: FilterChip(
            avatar: Icon(
              verifiedOnly ? Icons.verified : Icons.verified_outlined,
              color: verifiedOnly ? Colors.white : AppTheme.primary,
              size: 18,
            ),
            label: Text(s.verified),
            selected: verifiedOnly,
            onSelected: onVerifiedChanged,
            selectedColor: AppTheme.primary,
            checkmarkColor: Colors.white,
            labelStyle: TextStyle(
              color: verifiedOnly ? Colors.white : AppTheme.ink,
              fontWeight: FontWeight.w800,
            ),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFE7DDFB)),
          ),
        ),
      ],
    );
  }
}

// ignore: unused_element
class _CollectorProgress extends StatelessWidget {
  const _CollectorProgress();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DDFB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4C7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.emoji_events_outlined,
                  color: Color(0xFFB77900),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.levelTitle,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      s.xpUntilBadge,
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/profile'),
                child: Text(s.view),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: const LinearProgressIndicator(
              value: 0.74,
              minHeight: 9,
              backgroundColor: Color(0xFFEDE7F6),
              color: AppTheme.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Flexible(
          child: Text(
            subtitle,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  final Item item;

  const _ItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final app = MyApp.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _openItemTarget(context, item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _ItemImage(item: item),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (item.verified)
                          const Icon(
                            Icons.verified,
                            size: 18,
                            color: Color(0xFF16A34A),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.store} - ${ProductLocalizer.condition(context, item.condition)}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: item.tags.take(2).map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            ProductLocalizer.tag(context, tag),
                            style: const TextStyle(
                              color: Color(0xFF2563EB),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          app.money(item.price),
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          app.money(item.oldPrice),
                          style: const TextStyle(
                            color: AppTheme.muted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.star,
                          color: AppTheme.accent,
                          size: 17,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          item.rating.toStringAsFixed(1),
                          style: TextStyle(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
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
    );
  }
}

class _ItemImage extends StatelessWidget {
  final Item item;

  const _ItemImage({required this.item});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.network(
            item.image,
            width: 94,
            height: 112,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 94,
              height: 112,
              color: const Color(0xFFEDE7F6),
              child: const Icon(Icons.videogame_asset, color: AppTheme.primary),
            ),
          ),
        ),
        if (item.discountPercent > 0)
          Positioned(
            left: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '-${item.discountPercent}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyResults extends StatelessWidget {
  final VoidCallback onReset;

  const _EmptyResults({required this.onReset});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DDFB)),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off, color: AppTheme.primary, size: 48),
          const SizedBox(height: 12),
          Text(
            s.noMatchingDeals,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.noMatchingDealsBody,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.muted, height: 1.35),
          ),
          const SizedBox(height: 14),
          TextButton(onPressed: onReset, child: Text(s.resetFilters)),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final bool showAlerts;

  const _QuickActions({required this.showAlerts});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    return Row(
      children: [
        if (showAlerts) ...[
          Expanded(
            child: _ActionTile(
              icon: Icons.notifications_none,
              title: s.alerts,
              subtitle: s.priceDrops,
              onTap: () => Navigator.pushNamed(context, '/alerts'),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: _ActionTile(
            icon: Icons.favorite_border,
            title: s.favorites,
            subtitle: s.savedFinds,
            onTap: () => Navigator.pushNamed(context, '/favorites'),
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
