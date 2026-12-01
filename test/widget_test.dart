import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:texol_mobile_crm/app.dart';

void main() {
  testWidgets('TexolCrmApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: TexolCrmApp(),
      ),
    );
    expect(find.byType(TexolCrmApp), findsOneWidget);
  });
}
