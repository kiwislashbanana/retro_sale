// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SEn extends S {
  SEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Retro Finder';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get loginButton => 'Sign In';

  @override
  String get registerButton => 'Create Account';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get noAccount => 'Don\'t have an account?';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get home => 'Home';

  @override
  String get cart => 'Cart';

  @override
  String get favorites => 'Favorites';

  @override
  String get profile => 'Profile';

  @override
  String get alerts => 'Alerts';

  @override
  String get orders => 'Orders';

  @override
  String get settings => 'Settings';

  @override
  String get logout => 'Logout';

  @override
  String get language => 'Language';

  @override
  String get kazakh => 'Kazakh';

  @override
  String get russian => 'Russian';

  @override
  String get english => 'English';

  @override
  String get search => 'Search';

  @override
  String get filter => 'Filter';

  @override
  String get sort => 'Sort';

  @override
  String get price => 'Price';

  @override
  String get store => 'Store';

  @override
  String get description => 'Description';

  @override
  String get reviews => 'Reviews';

  @override
  String get addToCart => 'Add to Cart';

  @override
  String get addToFavorites => 'Add to Favorites';

  @override
  String get removeFromCart => 'Remove from Cart';

  @override
  String get removeFromFavorites => 'Remove from Favorites';

  @override
  String get checkout => 'Checkout';

  @override
  String get continueShipping => 'Continue Shopping';

  @override
  String get myOrders => 'My Orders';

  @override
  String get orderDetails => 'Order Details';

  @override
  String get trackOrder => 'Track Order';

  @override
  String get accountSettings => 'Account Settings';

  @override
  String get changePassword => 'Change Password';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get about => 'About';

  @override
  String get contactUs => 'Contact Us';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'Error';

  @override
  String get success => 'Success';

  @override
  String get warning => 'Warning';

  @override
  String get noData => 'No data available';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get submit => 'Submit';

  @override
  String get close => 'Close';

  @override
  String get preferences => 'Preferences';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get loginSubtitle =>
      'Sign in to save offers, watch prices, and keep your finds in one place.';

  @override
  String get heroSubtitle =>
      'Compare retro console offers from different marketplaces without opening every listing by hand.';

  @override
  String get createAccount => 'Create account';

  @override
  String get joinTitle => 'Create your Retro Finder profile';

  @override
  String get joinSubtitle =>
      'Save interesting listings, compare prices, and return to the best options later.';

  @override
  String get passwordMismatch => 'Passwords do not match';

  @override
  String get accountCreated => 'Account created';

  @override
  String get collectorDashboard => 'Your search hub';

  @override
  String get homeHeroTitle => 'Find the right console at the best price';

  @override
  String bestDiscount(String title, int percent) {
    return 'Good option right now: $title, $percent% below the previous price.';
  }

  @override
  String get deals => 'deals';

  @override
  String get xp => 'saved';

  @override
  String get streak => 'watched';

  @override
  String get searchHint => 'Enter a console: PSP, PlayStation 2, GameCube...';

  @override
  String get all => 'All';

  @override
  String get recommended => 'Recommended';

  @override
  String get lowestPrice => 'Lowest price';

  @override
  String get topRating => 'Top rating';

  @override
  String get fastDelivery => 'Fast delivery';

  @override
  String get verified => 'Verified';

  @override
  String get verifiedOnly => 'Verified stores only';

  @override
  String get levelTitle => 'Saved searches and watched offers';

  @override
  String get xpUntilBadge =>
      'We keep useful finds close while you compare prices.';

  @override
  String get view => 'View';

  @override
  String get foundForYou => 'Available offers';

  @override
  String activeListings(int count) {
    return '$count active listings';
  }

  @override
  String get noMatchingDeals => 'No matching deals';

  @override
  String get noMatchingDealsBody =>
      'Try another category, store, or turn off verified-only mode.';

  @override
  String get resetFilters => 'Reset filters';

  @override
  String get priceDrops => 'Price watch';

  @override
  String get trackFinds => 'Purchase history';

  @override
  String get liveData => 'Catalog is up to date';

  @override
  String get demoData => 'Showing saved offers: connection is unavailable';

  @override
  String get refresh => 'Refresh';

  @override
  String wasDiscount(int price, int percent) {
    return 'Was \$$price - $percent% off';
  }

  @override
  String get delivery => 'Delivery';

  @override
  String get condition => 'Condition';

  @override
  String get rating => 'Rating';

  @override
  String days(int count) {
    return '$count days';
  }

  @override
  String get addedToCart => 'Added to cart';

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String quantity(int count) {
    return 'Qty $count';
  }

  @override
  String total(int amount) {
    return 'Total: \$$amount';
  }

  @override
  String get yourCartEmpty => 'Your cart is empty';

  @override
  String get emptyCartBody =>
      'Add a retro find and it will appear here before checkout.';

  @override
  String get browseFinds => 'Browse finds';

  @override
  String get remove => 'Remove';

  @override
  String get orderPlaced => 'Order placed successfully';

  @override
  String get savedFinds => 'Saved finds';

  @override
  String get favoritesBody =>
      'Keep the best listings close while you compare prices.';

  @override
  String get noFavorites => 'No favorites yet.';

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String get ordersBody => 'Track purchases and delivery steps.';

  @override
  String get noOrders => 'No orders yet. Add items to your cart and check out.';

  @override
  String orderNumber(int id) {
    return 'Order #$id';
  }

  @override
  String itemsCount(int count) {
    return '$count items';
  }

  @override
  String get confirmed => 'Confirmed';

  @override
  String get watchPrices => 'Watch prices';

  @override
  String get alertsBody =>
      'Set a target price and get notified when a deal is ready.';

  @override
  String get createAlert => 'Create alert';

  @override
  String targetBelow(int price) {
    return 'Alert below \$$price';
  }

  @override
  String get targetPrice => 'Target price';

  @override
  String get selectProduct => 'Select product';

  @override
  String get noAlerts => 'No price alerts created yet.';

  @override
  String get dealReady => 'Deal reached your target';

  @override
  String get alertSaved => 'Alert saved';

  @override
  String get retroCollector => 'Retro console buyer';

  @override
  String signedIn(String email) {
    return 'Signed in as $email';
  }

  @override
  String get savedListings => 'Saved listings and watchlist';

  @override
  String get alertsSubtitle => 'Price drops and store updates';

  @override
  String get ordersSubtitle => 'Purchases and delivery tracking';

  @override
  String get settingsSubtitle =>
      'Language, price watch, and listing preferences';

  @override
  String get priceDropAlerts => 'Price drop alerts';

  @override
  String get priceDropAlertsBody => 'Notify me when watched items get cheaper';

  @override
  String get verifiedFirst => 'Verified stores first';

  @override
  String get verifiedFirstBody =>
      'Prioritize trusted sellers in recommendations';

  @override
  String get collectorXp => 'Show search summary';

  @override
  String get collectorXpBody =>
      'Show saved searches and watched offers on the home screen';

  @override
  String get categoryConsoles => 'Consoles';

  @override
  String get categoryHandhelds => 'Handhelds';

  @override
  String get categoryAccessories => 'Accessories';

  @override
  String get categoryMiniSystems => 'Mini systems';

  @override
  String get conditionRefurbished => 'Refurbished';

  @override
  String get conditionUsed => 'Used';

  @override
  String get conditionCollector => 'Collector';

  @override
  String get conditionNew => 'New';

  @override
  String get tagBestDeal => 'Best deal';

  @override
  String get tagHdmiReady => 'HDMI-ready';

  @override
  String get tagPopular => 'Popular';

  @override
  String get tagRareColor => 'Rare color';

  @override
  String get tagBatteryChecked => 'Battery checked';

  @override
  String get tagCollectorPick => 'Collector pick';

  @override
  String get tagLowStock => 'Low stock';

  @override
  String get tagNewShell => 'New shell';

  @override
  String get tagBacklit => 'Backlit';

  @override
  String get tagTested => 'Tested';

  @override
  String get tagFastShip => 'Fast ship';

  @override
  String get tagBoxIncluded => 'Box included';

  @override
  String get tagGiftReady => 'Gift-ready';

  @override
  String get tagWorkingConsole => 'Looks complete';

  @override
  String get tagShellOnly => 'Parts only';

  @override
  String get tagDamaged => 'Condition warning';

  @override
  String get tagSuspicious => 'Check details';

  @override
  String get tagRiskLow => 'Looks reliable';

  @override
  String get tagRiskMedium => 'Check before buying';

  @override
  String get tagRiskHigh => 'High purchase risk';

  @override
  String get tagControllerIncluded => 'Controller included';

  @override
  String get compareButton => 'Compare offers';

  @override
  String get cheapestOffer => 'Best price found';

  @override
  String get allMarketplaceOffers => 'All marketplace offers';

  @override
  String offersFoundFor(String query, int count) {
    return '$count offers for $query';
  }

  @override
  String get noMarketplaceOffers => 'No marketplace offers yet';

  @override
  String get noMarketplaceOffersBody =>
      'Try another console name, for example PSP, PlayStation 2, or GameCube.';

  @override
  String get cheapest => 'Best price';

  @override
  String get marketplace => 'marketplace';

  @override
  String get analyzedByMl => 'Listing checked';

  @override
  String mlConfidence(int percent) {
    return 'check score $percent%';
  }
}
