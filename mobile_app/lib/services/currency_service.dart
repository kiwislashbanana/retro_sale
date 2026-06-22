class CurrencyService {
  static const supportedCurrencies = ['USD', 'EUR', 'KZT', 'RUB', 'JPY', 'GBP'];

  static const symbols = {
    'USD': r'$',
    'EUR': '€',
    'KZT': '₸',
    'RUB': '₽',
    'JPY': '¥',
    'GBP': '£',
  };

  static const names = {
    'USD': 'USD - доллар США',
    'EUR': 'EUR - евро',
    'KZT': 'KZT - тенге',
    'RUB': 'RUB - рубль',
    'JPY': 'JPY - иена',
    'GBP': 'GBP - фунт',
  };

  static double convert({
    required double amount,
    required String from,
    required String to,
    required Map<String, double> usdRates,
  }) {
    final source = from.toUpperCase();
    final target = to.toUpperCase();
    if (source == target) return amount;
    final sourceRate = usdRates[source] ?? 1.0;
    final targetRate = usdRates[target] ?? 1.0;
    final amountUsd = amount / sourceRate;
    return amountUsd * targetRate;
  }

  static String format({
    required double amount,
    required String from,
    required String to,
    required Map<String, double> usdRates,
  }) {
    final converted = convert(
      amount: amount,
      from: from,
      to: to,
      usdRates: usdRates,
    );
    final code = to.toUpperCase();
    final symbol = symbols[code] ?? code;
    final fractionDigits = code == 'JPY' || code == 'KZT' || code == 'RUB'
        ? 0
        : 2;
    final value = converted.toStringAsFixed(fractionDigits);
    if (code == 'USD' || code == 'EUR' || code == 'JPY' || code == 'GBP') {
      return '$symbol$value';
    }
    return '$value $symbol';
  }
}
