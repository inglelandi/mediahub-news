import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/ui/profile/account_rows.dart';

void main() {
  testWidgets('without Firebase config the sign-in row is disabled',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AccountRows(auth: null))),
    );
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Not available yet'), findsOneWidget);
    expect(tester.widget<ListTile>(find.byType(ListTile)).enabled, isFalse);
  });
}
