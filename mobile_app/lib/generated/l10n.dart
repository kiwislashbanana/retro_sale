import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'l10n_en.dart';
import 'l10n_kk.dart';
import 'l10n_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of S
/// returned by `S.of(context)`.
///
/// Applications need to include `S.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: S.localizationsDelegates,
///   supportedLocales: S.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the S.supportedLocales
/// property.
abstract class S {
  S(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static S? of(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('kk'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Retro Finder'**
  String get appTitle;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get loginButton;

  /// No description provided for @registerButton.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get registerButton;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccount;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alerts;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @kazakh.
  ///
  /// In en, this message translates to:
  /// **'Kazakh'**
  String get kazakh;

  /// No description provided for @russian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get russian;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviews;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get addToCart;

  /// No description provided for @addToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to Favorites'**
  String get addToFavorites;

  /// No description provided for @removeFromCart.
  ///
  /// In en, this message translates to:
  /// **'Remove from Cart'**
  String get removeFromCart;

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from Favorites'**
  String get removeFromFavorites;

  /// No description provided for @checkout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkout;

  /// No description provided for @continueShipping.
  ///
  /// In en, this message translates to:
  /// **'Continue Shopping'**
  String get continueShipping;

  /// No description provided for @myOrders.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get myOrders;

  /// No description provided for @orderDetails.
  ///
  /// In en, this message translates to:
  /// **'Order Details'**
  String get orderDetails;

  /// No description provided for @trackOrder.
  ///
  /// In en, this message translates to:
  /// **'Track Order'**
  String get trackOrder;

  /// No description provided for @accountSettings.
  ///
  /// In en, this message translates to:
  /// **'Account Settings'**
  String get accountSettings;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @contactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactUs;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get warning;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get noData;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save offers, watch prices, and keep your finds in one place.'**
  String get loginSubtitle;

  /// No description provided for @heroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compare retro console offers from different marketplaces without opening every listing by hand.'**
  String get heroSubtitle;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @joinTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your Retro Finder profile'**
  String get joinTitle;

  /// No description provided for @joinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save interesting listings, compare prices, and return to the best options later.'**
  String get joinSubtitle;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordMismatch;

  /// No description provided for @accountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created'**
  String get accountCreated;

  /// No description provided for @collectorDashboard.
  ///
  /// In en, this message translates to:
  /// **'Your search hub'**
  String get collectorDashboard;

  /// No description provided for @homeHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Find the right console at the best price'**
  String get homeHeroTitle;

  /// No description provided for @bestDiscount.
  ///
  /// In en, this message translates to:
  /// **'Good option right now: {title}, {percent}% below the previous price.'**
  String bestDiscount(String title, int percent);

  /// No description provided for @deals.
  ///
  /// In en, this message translates to:
  /// **'deals'**
  String get deals;

  /// No description provided for @xp.
  ///
  /// In en, this message translates to:
  /// **'saved'**
  String get xp;

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'watched'**
  String get streak;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a console: PSP, PlayStation 2, GameCube...'**
  String get searchHint;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recommended;

  /// No description provided for @lowestPrice.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get lowestPrice;

  /// No description provided for @topRating.
  ///
  /// In en, this message translates to:
  /// **'Top rating'**
  String get topRating;

  /// No description provided for @fastDelivery.
  ///
  /// In en, this message translates to:
  /// **'Fast delivery'**
  String get fastDelivery;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @verifiedOnly.
  ///
  /// In en, this message translates to:
  /// **'Verified stores only'**
  String get verifiedOnly;

  /// No description provided for @levelTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved searches and watched offers'**
  String get levelTitle;

  /// No description provided for @xpUntilBadge.
  ///
  /// In en, this message translates to:
  /// **'We keep useful finds close while you compare prices.'**
  String get xpUntilBadge;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @foundForYou.
  ///
  /// In en, this message translates to:
  /// **'Available offers'**
  String get foundForYou;

  /// No description provided for @activeListings.
  ///
  /// In en, this message translates to:
  /// **'{count} active listings'**
  String activeListings(int count);

  /// No description provided for @noMatchingDeals.
  ///
  /// In en, this message translates to:
  /// **'No matching deals'**
  String get noMatchingDeals;

  /// No description provided for @noMatchingDealsBody.
  ///
  /// In en, this message translates to:
  /// **'Try another category, store, or turn off verified-only mode.'**
  String get noMatchingDealsBody;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get resetFilters;

  /// No description provided for @priceDrops.
  ///
  /// In en, this message translates to:
  /// **'Price watch'**
  String get priceDrops;

  /// No description provided for @trackFinds.
  ///
  /// In en, this message translates to:
  /// **'Purchase history'**
  String get trackFinds;

  /// No description provided for @liveData.
  ///
  /// In en, this message translates to:
  /// **'Catalog is up to date'**
  String get liveData;

  /// No description provided for @demoData.
  ///
  /// In en, this message translates to:
  /// **'Showing saved offers: connection is unavailable'**
  String get demoData;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @wasDiscount.
  ///
  /// In en, this message translates to:
  /// **'Was \${price} - {percent}% off'**
  String wasDiscount(int price, int percent);

  /// No description provided for @delivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get delivery;

  /// No description provided for @condition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get condition;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String days(int count);

  /// No description provided for @addedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added to cart'**
  String get addedToCart;

  /// No description provided for @addedToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get addedToFavorites;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Qty {count}'**
  String quantity(int count);

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total: \${amount}'**
  String total(int amount);

  /// No description provided for @yourCartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get yourCartEmpty;

  /// No description provided for @emptyCartBody.
  ///
  /// In en, this message translates to:
  /// **'Add a retro find and it will appear here before checkout.'**
  String get emptyCartBody;

  /// No description provided for @browseFinds.
  ///
  /// In en, this message translates to:
  /// **'Browse finds'**
  String get browseFinds;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @orderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Order placed successfully'**
  String get orderPlaced;

  /// No description provided for @savedFinds.
  ///
  /// In en, this message translates to:
  /// **'Saved finds'**
  String get savedFinds;

  /// No description provided for @favoritesBody.
  ///
  /// In en, this message translates to:
  /// **'Keep the best listings close while you compare prices.'**
  String get favoritesBody;

  /// No description provided for @noFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet.'**
  String get noFavorites;

  /// No description provided for @removedFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get removedFromFavorites;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get recentActivity;

  /// No description provided for @ordersBody.
  ///
  /// In en, this message translates to:
  /// **'Track purchases and delivery steps.'**
  String get ordersBody;

  /// No description provided for @noOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders yet. Add items to your cart and check out.'**
  String get noOrders;

  /// No description provided for @orderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order #{id}'**
  String orderNumber(int id);

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String itemsCount(int count);

  /// No description provided for @confirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get confirmed;

  /// No description provided for @watchPrices.
  ///
  /// In en, this message translates to:
  /// **'Watch prices'**
  String get watchPrices;

  /// No description provided for @alertsBody.
  ///
  /// In en, this message translates to:
  /// **'Set a target price and get notified when a deal is ready.'**
  String get alertsBody;

  /// No description provided for @createAlert.
  ///
  /// In en, this message translates to:
  /// **'Create alert'**
  String get createAlert;

  /// No description provided for @targetBelow.
  ///
  /// In en, this message translates to:
  /// **'Alert below \${price}'**
  String targetBelow(int price);

  /// No description provided for @targetPrice.
  ///
  /// In en, this message translates to:
  /// **'Target price'**
  String get targetPrice;

  /// No description provided for @selectProduct.
  ///
  /// In en, this message translates to:
  /// **'Select product'**
  String get selectProduct;

  /// No description provided for @noAlerts.
  ///
  /// In en, this message translates to:
  /// **'No price alerts created yet.'**
  String get noAlerts;

  /// No description provided for @dealReady.
  ///
  /// In en, this message translates to:
  /// **'Deal reached your target'**
  String get dealReady;

  /// No description provided for @alertSaved.
  ///
  /// In en, this message translates to:
  /// **'Alert saved'**
  String get alertSaved;

  /// No description provided for @retroCollector.
  ///
  /// In en, this message translates to:
  /// **'Retro console buyer'**
  String get retroCollector;

  /// No description provided for @signedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String signedIn(String email);

  /// No description provided for @savedListings.
  ///
  /// In en, this message translates to:
  /// **'Saved listings and watchlist'**
  String get savedListings;

  /// No description provided for @alertsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Price drops and store updates'**
  String get alertsSubtitle;

  /// No description provided for @ordersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Purchases and delivery tracking'**
  String get ordersSubtitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Language, price watch, and listing preferences'**
  String get settingsSubtitle;

  /// No description provided for @priceDropAlerts.
  ///
  /// In en, this message translates to:
  /// **'Price drop alerts'**
  String get priceDropAlerts;

  /// No description provided for @priceDropAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'Notify me when watched items get cheaper'**
  String get priceDropAlertsBody;

  /// No description provided for @verifiedFirst.
  ///
  /// In en, this message translates to:
  /// **'Verified stores first'**
  String get verifiedFirst;

  /// No description provided for @verifiedFirstBody.
  ///
  /// In en, this message translates to:
  /// **'Prioritize trusted sellers in recommendations'**
  String get verifiedFirstBody;

  /// No description provided for @collectorXp.
  ///
  /// In en, this message translates to:
  /// **'Show search summary'**
  String get collectorXp;

  /// No description provided for @collectorXpBody.
  ///
  /// In en, this message translates to:
  /// **'Show saved searches and watched offers on the home screen'**
  String get collectorXpBody;

  /// No description provided for @categoryConsoles.
  ///
  /// In en, this message translates to:
  /// **'Consoles'**
  String get categoryConsoles;

  /// No description provided for @categoryHandhelds.
  ///
  /// In en, this message translates to:
  /// **'Handhelds'**
  String get categoryHandhelds;

  /// No description provided for @categoryAccessories.
  ///
  /// In en, this message translates to:
  /// **'Accessories'**
  String get categoryAccessories;

  /// No description provided for @categoryMiniSystems.
  ///
  /// In en, this message translates to:
  /// **'Mini systems'**
  String get categoryMiniSystems;

  /// No description provided for @conditionRefurbished.
  ///
  /// In en, this message translates to:
  /// **'Refurbished'**
  String get conditionRefurbished;

  /// No description provided for @conditionUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get conditionUsed;

  /// No description provided for @conditionCollector.
  ///
  /// In en, this message translates to:
  /// **'Collector'**
  String get conditionCollector;

  /// No description provided for @conditionNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get conditionNew;

  /// No description provided for @tagBestDeal.
  ///
  /// In en, this message translates to:
  /// **'Best deal'**
  String get tagBestDeal;

  /// No description provided for @tagHdmiReady.
  ///
  /// In en, this message translates to:
  /// **'HDMI-ready'**
  String get tagHdmiReady;

  /// No description provided for @tagPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get tagPopular;

  /// No description provided for @tagRareColor.
  ///
  /// In en, this message translates to:
  /// **'Rare color'**
  String get tagRareColor;

  /// No description provided for @tagBatteryChecked.
  ///
  /// In en, this message translates to:
  /// **'Battery checked'**
  String get tagBatteryChecked;

  /// No description provided for @tagCollectorPick.
  ///
  /// In en, this message translates to:
  /// **'Collector pick'**
  String get tagCollectorPick;

  /// No description provided for @tagLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get tagLowStock;

  /// No description provided for @tagNewShell.
  ///
  /// In en, this message translates to:
  /// **'New shell'**
  String get tagNewShell;

  /// No description provided for @tagBacklit.
  ///
  /// In en, this message translates to:
  /// **'Backlit'**
  String get tagBacklit;

  /// No description provided for @tagTested.
  ///
  /// In en, this message translates to:
  /// **'Tested'**
  String get tagTested;

  /// No description provided for @tagFastShip.
  ///
  /// In en, this message translates to:
  /// **'Fast ship'**
  String get tagFastShip;

  /// No description provided for @tagBoxIncluded.
  ///
  /// In en, this message translates to:
  /// **'Box included'**
  String get tagBoxIncluded;

  /// No description provided for @tagGiftReady.
  ///
  /// In en, this message translates to:
  /// **'Gift-ready'**
  String get tagGiftReady;

  /// No description provided for @tagWorkingConsole.
  ///
  /// In en, this message translates to:
  /// **'Looks complete'**
  String get tagWorkingConsole;

  /// No description provided for @tagShellOnly.
  ///
  /// In en, this message translates to:
  /// **'Parts only'**
  String get tagShellOnly;

  /// No description provided for @tagDamaged.
  ///
  /// In en, this message translates to:
  /// **'Condition warning'**
  String get tagDamaged;

  /// No description provided for @tagSuspicious.
  ///
  /// In en, this message translates to:
  /// **'Check details'**
  String get tagSuspicious;

  /// No description provided for @tagRiskLow.
  ///
  /// In en, this message translates to:
  /// **'Looks reliable'**
  String get tagRiskLow;

  /// No description provided for @tagRiskMedium.
  ///
  /// In en, this message translates to:
  /// **'Check before buying'**
  String get tagRiskMedium;

  /// No description provided for @tagRiskHigh.
  ///
  /// In en, this message translates to:
  /// **'High purchase risk'**
  String get tagRiskHigh;

  /// No description provided for @tagControllerIncluded.
  ///
  /// In en, this message translates to:
  /// **'Controller included'**
  String get tagControllerIncluded;

  /// No description provided for @compareButton.
  ///
  /// In en, this message translates to:
  /// **'Compare offers'**
  String get compareButton;

  /// No description provided for @cheapestOffer.
  ///
  /// In en, this message translates to:
  /// **'Best price found'**
  String get cheapestOffer;

  /// No description provided for @allMarketplaceOffers.
  ///
  /// In en, this message translates to:
  /// **'All marketplace offers'**
  String get allMarketplaceOffers;

  /// No description provided for @offersFoundFor.
  ///
  /// In en, this message translates to:
  /// **'{count} offers for {query}'**
  String offersFoundFor(String query, int count);

  /// No description provided for @noMarketplaceOffers.
  ///
  /// In en, this message translates to:
  /// **'No marketplace offers yet'**
  String get noMarketplaceOffers;

  /// No description provided for @noMarketplaceOffersBody.
  ///
  /// In en, this message translates to:
  /// **'Try another console name, for example PSP, PlayStation 2, or GameCube.'**
  String get noMarketplaceOffersBody;

  /// No description provided for @cheapest.
  ///
  /// In en, this message translates to:
  /// **'Best price'**
  String get cheapest;

  /// No description provided for @marketplace.
  ///
  /// In en, this message translates to:
  /// **'marketplace'**
  String get marketplace;

  /// No description provided for @analyzedByMl.
  ///
  /// In en, this message translates to:
  /// **'Listing checked'**
  String get analyzedByMl;

  /// No description provided for @mlConfidence.
  ///
  /// In en, this message translates to:
  /// **'check score {percent}%'**
  String mlConfidence(int percent);
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  Future<S> load(Locale locale) {
    return SynchronousFuture<S>(lookupS(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'kk', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_SDelegate old) => false;
}

S lookupS(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return SEn();
    case 'kk':
      return SKk();
    case 'ru':
      return SRu();
  }

  throw FlutterError(
    'S.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
