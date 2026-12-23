import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/ui/profile/account_rows.dart';

void main() {
  testWidgets('without Firebase config the sign-in row is disabled',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AccountRows(auth: null))),
    );
    expect(find.text('Σύνδεση'), findsOneWidget);
    expect(find.text('Δεν είναι ακόμη διαθέσιμη'), findsOneWidget);
    expect(tester.widget<ListTile>(find.byType(ListTile)).enabled, isFalse);
  });

  test('Firebase errors read in Greek, unknown ones with their code', () {
    expect(authErrorText('wrong-password'), 'Λάθος email ή κωδικός.');
    expect(authErrorText('new-code'), contains('(new-code)'));
  });
}
