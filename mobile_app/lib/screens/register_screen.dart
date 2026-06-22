import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../generated/l10n.dart';
import '../services/alert_watcher_service.dart';
import '../services/auth_service.dart';
import '../services/push_token_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  final codeController = TextEditingController();
  String selectedCountry = 'KZ';
  bool loading = false;
  bool codeSent = false;
  bool obscurePassword = true;
  bool obscureConfirm = true;
  String? devCode;

  static const countries = [
    ('KZ', 'Казахстан'),
    ('US', 'США'),
    ('RU', 'Россия'),
    ('DE', 'Германия'),
    ('GB', 'Великобритания'),
    ('JP', 'Япония'),
  ];

  String? _validateName(String? value) {
    final name = (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.length < 2) return 'Введите имя';
    if (name.length > 80) return 'Имя слишком длинное';
    final valid = RegExp(
      r"^[A-Za-zА-Яа-яЁёІіӘәҒғҚқҢңӨөҰұҮүҺһ\s'-]+$",
    ).hasMatch(name);
    if (!valid) return 'В имени можно использовать только буквы';
    return null;
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Введите email';
    final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!valid) return 'Введите корректный email';
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.length < 8) return 'Минимум 8 символов';
    if (!RegExp(r'[A-Za-zА-Яа-я]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      return 'Добавьте буквы и цифры';
    }
    return null;
  }

  String? _validateConfirm(String? value) {
    if (value != passwordController.text) return 'Пароли не совпадают';
    return null;
  }

  Future<void> sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => loading = true);
    final result = await AuthService.requestRegistrationCode(
      nameController.text.trim(),
      emailController.text.trim(),
      passwordController.text.trim(),
      country: selectedCountry,
      deliveryCountry: selectedCountry,
    );
    if (!mounted) return;
    setState(() => loading = false);

    if (!result.ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.error!)));
      return;
    }

    setState(() {
      codeSent = true;
      devCode = result.devCode;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.emailSent
              ? 'Код отправлен на почту'
              : 'Почта не настроена. Используйте тестовый код ниже.',
        ),
      ),
    );
  }

  Future<void> resendCode() async {
    if (loading) return;
    setState(() => loading = true);
    final result = await AuthService.requestRegistrationCode(
      nameController.text.trim(),
      emailController.text.trim(),
      passwordController.text.trim(),
      country: selectedCountry,
      deliveryCountry: selectedCountry,
    );
    if (!mounted) return;
    setState(() {
      loading = false;
      devCode = result.devCode;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.ok
              ? 'Код отправлен повторно'
              : result.error ?? 'Не удалось отправить код',
        ),
      ),
    );
  }

  Future<void> verifyCode() async {
    final s = S.of(context)!;
    final code = codeController.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Введите 6 цифр из письма')));
      return;
    }

    setState(() => loading = true);
    final error = await AuthService.verifyRegistrationCode(
      emailController.text.trim(),
      code,
    );
    if (!mounted) return;
    setState(() => loading = false);

    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.accountCreated)));
    await PushTokenService.registerDevice();
    if (!mounted) return;
    AlertWatcherService.start();
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
  }

  void editRegistrationData() {
    setState(() {
      codeSent = false;
      devCode = null;
      codeController.clear();
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(s.createAccount)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.primaryDark,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.mark_email_read_outlined,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      codeSent ? 'Подтвердите почту' : s.joinTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      codeSent
                          ? 'Мы отправили 6-значный код на ${emailController.text.trim()}.'
                          : 'Создайте аккаунт и выберите страну доставки. По ней приложение будет рассчитывать дату получения товара.',
                      style: const TextStyle(
                        color: Color(0xFFE9D5FF),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: nameController,
                textInputAction: TextInputAction.next,
                enabled: !codeSent,
                validator: _validateName,
                decoration: const InputDecoration(
                  labelText: 'Имя',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                enabled: !codeSent,
                validator: _validateEmail,
                decoration: InputDecoration(
                  labelText: s.email,
                  prefixIcon: const Icon(Icons.mail_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: passwordController,
                obscureText: obscurePassword,
                textInputAction: TextInputAction.next,
                enabled: !codeSent,
                validator: _validatePassword,
                decoration: InputDecoration(
                  labelText: s.password,
                  helperText: 'Минимум 8 символов, буквы и цифры',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: obscurePassword
                        ? 'Показать пароль'
                        : 'Скрыть пароль',
                    onPressed: () =>
                        setState(() => obscurePassword = !obscurePassword),
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: confirmController,
                obscureText: obscureConfirm,
                textInputAction: TextInputAction.next,
                enabled: !codeSent,
                validator: _validateConfirm,
                decoration: InputDecoration(
                  labelText: s.confirmPassword,
                  prefixIcon: const Icon(Icons.verified_user_outlined),
                  suffixIcon: IconButton(
                    tooltip: obscureConfirm
                        ? 'Показать пароль'
                        : 'Скрыть пароль',
                    onPressed: () =>
                        setState(() => obscureConfirm = !obscureConfirm),
                    icon: Icon(
                      obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedCountry,
                decoration: const InputDecoration(
                  labelText: 'Страна доставки',
                  prefixIcon: Icon(Icons.public),
                ),
                items: countries
                    .map(
                      (country) => DropdownMenuItem(
                        value: country.$1,
                        child: Text(country.$2),
                      ),
                    )
                    .toList(),
                onChanged: loading || codeSent
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() => selectedCountry = value);
                      },
              ),
              if (codeSent) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: codeController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => verifyCode(),
                  decoration: InputDecoration(
                    labelText: 'Код из письма',
                    helperText: devCode == null
                        ? 'Проверьте почту и введите 6 цифр'
                        : 'Тестовый код: $devCode',
                    prefixIcon: const Icon(Icons.password_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: loading ? null : editRegistrationData,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Изменить данные'),
                ),
                TextButton.icon(
                  onPressed: loading ? null : resendCode,
                  icon: const Icon(Icons.refresh_outlined),
                  label: const Text('Отправить код еще раз'),
                ),
              ],
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: loading ? null : (codeSent ? verifyCode : sendCode),
                child: loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(codeSent ? 'Подтвердить код' : 'Получить код'),
              ),
              const SizedBox(height: 14),
              Text(
                codeSent
                    ? 'Если код не пришёл, проверьте папку “Спам” или измените данные и запросите код заново.'
                    : 'После регистрации страна доставки будет использоваться в расчёте сроков доставки.',
                style: TextStyle(color: colors.onSurfaceVariant, height: 1.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
