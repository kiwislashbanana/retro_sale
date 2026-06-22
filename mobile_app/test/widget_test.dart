import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_app/main.dart';
import 'package:mobile_app/screens/login_screen.dart';

void main() {
  testWidgets('shows the login screen first', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Retro Finder'), findsOneWidget);
    expect(find.text('Рады вас видеть'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
  });

  testWidgets('changes language from settings', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(LoginScreen));
    Navigator.of(context).pushNamed('/settings');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Английский'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
  });
}
