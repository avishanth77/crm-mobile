import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:texol_mobile_crm/app.dart';
import 'package:texol_mobile_crm/presentation/screens/auth/login_screen.dart';

void main() {
  testWidgets('TexolCrmApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: TexolCrmApp(),
      ),
    );
    expect(find.byType(TexolCrmApp), findsOneWidget);
  });

  testWidgets('LoginScreen shows production UI without dev server settings',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    expect(find.text('Texol CRM'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.textContaining('Server:'), findsNothing);
    expect(find.text('Backend Server Settings'), findsNothing);
    expect(find.text('Ping Test'), findsNothing);
  });

  testWidgets('LoginScreen renders without overflow on compact and tablet viewports',
      (WidgetTester tester) async {
    for (final size in const [Size(320, 568), Size(800, 1024)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign In'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
