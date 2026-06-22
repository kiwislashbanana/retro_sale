// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class SRu extends S {
  SRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Retro Finder';

  @override
  String get login => 'Войти';

  @override
  String get register => 'Создать аккаунт';

  @override
  String get email => 'Электронная почта';

  @override
  String get password => 'Пароль';

  @override
  String get confirmPassword => 'Повторите пароль';

  @override
  String get loginButton => 'Войти';

  @override
  String get registerButton => 'Создать аккаунт';

  @override
  String get forgotPassword => 'Забыли пароль?';

  @override
  String get noAccount => 'Еще нет аккаунта?';

  @override
  String get alreadyHaveAccount => 'Уже есть аккаунт?';

  @override
  String get home => 'Главная';

  @override
  String get cart => 'Корзина';

  @override
  String get favorites => 'Избранное';

  @override
  String get profile => 'Профиль';

  @override
  String get alerts => 'Отслеживание';

  @override
  String get orders => 'Покупки';

  @override
  String get settings => 'Настройки';

  @override
  String get logout => 'Выйти';

  @override
  String get language => 'Язык';

  @override
  String get kazakh => 'Казахский';

  @override
  String get russian => 'Русский';

  @override
  String get english => 'Английский';

  @override
  String get search => 'Поиск';

  @override
  String get filter => 'Фильтр';

  @override
  String get sort => 'Сортировка';

  @override
  String get price => 'Цена';

  @override
  String get store => 'Магазин';

  @override
  String get description => 'Описание';

  @override
  String get reviews => 'Отзывы';

  @override
  String get addToCart => 'Добавить в корзину';

  @override
  String get addToFavorites => 'Сохранить';

  @override
  String get removeFromCart => 'Убрать из корзины';

  @override
  String get removeFromFavorites => 'Убрать из избранного';

  @override
  String get checkout => 'Оформить покупку';

  @override
  String get continueShipping => 'Вернуться к покупкам';

  @override
  String get myOrders => 'Мои покупки';

  @override
  String get orderDetails => 'Детали покупки';

  @override
  String get trackOrder => 'Посмотреть покупку';

  @override
  String get accountSettings => 'Настройки аккаунта';

  @override
  String get changePassword => 'Изменить пароль';

  @override
  String get deleteAccount => 'Удалить аккаунт';

  @override
  String get about => 'О приложении';

  @override
  String get contactUs => 'Связаться с нами';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get termsOfService => 'Условия использования';

  @override
  String get loading => 'Загружаем...';

  @override
  String get error => 'Что-то пошло не так';

  @override
  String get success => 'Готово';

  @override
  String get warning => 'Обратите внимание';

  @override
  String get noData => 'Пока ничего нет';

  @override
  String get retry => 'Попробовать еще раз';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get edit => 'Изменить';

  @override
  String get back => 'Назад';

  @override
  String get next => 'Далее';

  @override
  String get previous => 'Назад';

  @override
  String get submit => 'Отправить';

  @override
  String get close => 'Закрыть';

  @override
  String get preferences => 'Предпочтения';

  @override
  String get welcomeBack => 'Рады вас видеть';

  @override
  String get loginSubtitle =>
      'Войдите, чтобы сохранять предложения, следить за ценами и возвращаться к лучшим находкам.';

  @override
  String get heroSubtitle =>
      'Сравнивайте предложения на ретро-консоли с разных площадок без лишнего ручного поиска.';

  @override
  String get createAccount => 'Создать аккаунт';

  @override
  String get joinTitle => 'Создайте профиль Retro Finder';

  @override
  String get joinSubtitle =>
      'Сохраняйте интересные варианты, сравнивайте цены и возвращайтесь к лучшим предложениям позже.';

  @override
  String get passwordMismatch => 'Пароли отличаются. Проверьте их еще раз.';

  @override
  String get accountCreated => 'Аккаунт готов. Теперь можно войти.';

  @override
  String get collectorDashboard => 'Ваш поиск';

  @override
  String get homeHeroTitle => 'Найдите нужную консоль по лучшей цене';

  @override
  String bestDiscount(String title, int percent) {
    return 'Хороший вариант сейчас: $title, на $percent% дешевле прежней цены.';
  }

  @override
  String get deals => 'товаров';

  @override
  String get xp => 'сохранено';

  @override
  String get streak => 'следим';

  @override
  String get searchHint => 'Введите консоль: PSP, PlayStation 2, GameCube...';

  @override
  String get all => 'Все';

  @override
  String get recommended => 'Сначала лучшие';

  @override
  String get lowestPrice => 'Сначала дешевле';

  @override
  String get topRating => 'Высокий рейтинг';

  @override
  String get fastDelivery => 'Быстрая доставка';

  @override
  String get verified => 'Надежные';

  @override
  String get verifiedOnly => 'Показать только надежные магазины';

  @override
  String get levelTitle => 'Сохраненные поиски и предложения';

  @override
  String get xpUntilBadge =>
      'Держим полезные варианты рядом, пока вы сравниваете цены.';

  @override
  String get view => 'Посмотреть';

  @override
  String get foundForYou => 'Доступные предложения';

  @override
  String activeListings(int count) {
    return 'Предложений: $count';
  }

  @override
  String get noMatchingDeals => 'Пока ничего подходящего';

  @override
  String get noMatchingDealsBody =>
      'Попробуйте изменить запрос, выбрать другую категорию или отключить фильтр надежных магазинов.';

  @override
  String get resetFilters => 'Показать все';

  @override
  String get priceDrops => 'Следим за ценой';

  @override
  String get trackFinds => 'История покупок';

  @override
  String get liveData => 'Каталог обновлен';

  @override
  String get demoData => 'Показываем сохраненные предложения: нет соединения';

  @override
  String get refresh => 'Обновить';

  @override
  String wasDiscount(int price, int percent) {
    return 'Раньше стоило \$$price, сейчас дешевле на $percent%';
  }

  @override
  String get delivery => 'Доставка';

  @override
  String get condition => 'Состояние';

  @override
  String get rating => 'Рейтинг';

  @override
  String days(int count) {
    return '$count дн.';
  }

  @override
  String get addedToCart => 'Добавили в корзину';

  @override
  String get addedToFavorites => 'Сохранили в избранное';

  @override
  String quantity(int count) {
    return 'Количество: $count';
  }

  @override
  String total(int amount) {
    return 'Итого: \$$amount';
  }

  @override
  String get yourCartEmpty => 'В корзине пока пусто';

  @override
  String get emptyCartBody =>
      'Добавьте понравившийся товар, и он появится здесь перед оформлением.';

  @override
  String get browseFinds => 'Перейти к товарам';

  @override
  String get remove => 'Убрать';

  @override
  String get orderPlaced => 'Покупка оформлена. Мы сохранили ее в истории.';

  @override
  String get savedFinds => 'Ваши сохраненные товары';

  @override
  String get favoritesBody =>
      'Здесь удобно держать варианты, пока вы сравниваете цену и состояние.';

  @override
  String get noFavorites => 'Вы пока ничего не сохранили.';

  @override
  String get removedFromFavorites => 'Убрали из избранного';

  @override
  String get recentActivity => 'История покупок';

  @override
  String get ordersBody => 'Здесь появятся оформленные покупки и их состав.';

  @override
  String get noOrders =>
      'Покупок еще нет. Добавьте товар в корзину и оформите заказ.';

  @override
  String orderNumber(int id) {
    return 'Покупка №$id';
  }

  @override
  String itemsCount(int count) {
    return 'Товаров: $count';
  }

  @override
  String get confirmed => 'Оформлена';

  @override
  String get watchPrices => 'Не пропустите хорошую цену';

  @override
  String get alertsBody =>
      'Выберите товар и желаемую цену. Мы покажем, когда предложение станет выгоднее.';

  @override
  String get createAlert => 'Добавить отслеживание';

  @override
  String targetBelow(int price) {
    return 'Ждем цену до \$$price';
  }

  @override
  String get targetPrice => 'Цена, при которой стоит брать';

  @override
  String get selectProduct => 'Какой товар отслеживать?';

  @override
  String get noAlerts => 'Вы еще не отслеживаете цены.';

  @override
  String get dealReady => 'Цена уже подходит';

  @override
  String get alertSaved => 'Будем следить за ценой';

  @override
  String get retroCollector => 'Покупатель ретро-консолей';

  @override
  String signedIn(String email) {
    return 'Вы вошли как $email';
  }

  @override
  String get savedListings => 'Сохраненные предложения';

  @override
  String get alertsSubtitle => 'Напомним, когда цена станет лучше';

  @override
  String get ordersSubtitle => 'Оформленные покупки и их состав';

  @override
  String get settingsSubtitle => 'Язык, отслеживание цен и порядок предложений';

  @override
  String get priceDropAlerts => 'Следить за снижением цен';

  @override
  String get priceDropAlertsBody =>
      'Показывать раздел отслеживания и напоминать о выгодных ценах';

  @override
  String get verifiedFirst => 'Сначала надежные продавцы';

  @override
  String get verifiedFirstBody =>
      'Выше показывать товары из проверенных магазинов';

  @override
  String get collectorXp => 'Показывать сводку поиска';

  @override
  String get collectorXpBody =>
      'Показывать сохраненные поиски и отслеживаемые предложения на главной';

  @override
  String get categoryConsoles => 'Консоли';

  @override
  String get categoryHandhelds => 'Портативные консоли';

  @override
  String get categoryAccessories => 'Аксессуары';

  @override
  String get categoryMiniSystems => 'Мини-системы';

  @override
  String get conditionRefurbished => 'Восстановленное';

  @override
  String get conditionUsed => 'Б/у';

  @override
  String get conditionCollector => 'Коллекционное';

  @override
  String get conditionNew => 'Новое';

  @override
  String get tagBestDeal => 'Хорошая цена';

  @override
  String get tagHdmiReady => 'Готово к HDMI';

  @override
  String get tagPopular => 'Часто смотрят';

  @override
  String get tagRareColor => 'Редкий цвет';

  @override
  String get tagBatteryChecked => 'Батарея проверена';

  @override
  String get tagCollectorPick => 'Для коллекции';

  @override
  String get tagLowStock => 'Осталось мало';

  @override
  String get tagNewShell => 'Новый корпус';

  @override
  String get tagBacklit => 'Есть подсветка';

  @override
  String get tagTested => 'Проверено продавцом';

  @override
  String get tagFastShip => 'Быстрая отправка';

  @override
  String get tagBoxIncluded => 'Есть коробка';

  @override
  String get tagGiftReady => 'Можно брать в подарок';

  @override
  String get tagWorkingConsole => 'Похоже, комплект полный';

  @override
  String get tagShellOnly => 'Только корпус или детали';

  @override
  String get tagDamaged => 'Есть вопросы к состоянию';

  @override
  String get tagSuspicious => 'Лучше уточнить детали';

  @override
  String get tagRiskLow => 'Выглядит надежно';

  @override
  String get tagRiskMedium => 'Проверьте перед покупкой';

  @override
  String get tagRiskHigh => 'Высокий риск покупки';

  @override
  String get tagControllerIncluded => 'Геймпад в комплекте';

  @override
  String get compareButton => 'Сравнить предложения';

  @override
  String get cheapestOffer => 'Лучшая цена';

  @override
  String get allMarketplaceOffers => 'Все предложения';

  @override
  String offersFoundFor(String query, int count) {
    return '$count предложений по запросу $query';
  }

  @override
  String get noMarketplaceOffers => 'Пока не нашли подходящих предложений';

  @override
  String get noMarketplaceOffersBody =>
      'Попробуйте другое название консоли: например PSP, PlayStation 2 или GameCube.';

  @override
  String get cheapest => 'Лучшая цена';

  @override
  String get marketplace => 'площадка';

  @override
  String get analyzedByMl => 'Проверка объявления';

  @override
  String mlConfidence(int percent) {
    return 'оценка $percent%';
  }
}
