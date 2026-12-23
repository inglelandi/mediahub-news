import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/sources.dart';
import 'package:mediahub_news/ui/feed/page_packer.dart';
import 'package:mediahub_news/ui/feed/story_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Article article(int id, {required bool image}) => Article(
        id: id,
        source: sources[id % sources.length],
        date: DateTime.utc(2026, 12, 23),
        link: Uri.parse('https://s.test/$id'),
        title: '$id Σταδιακή κατάργηση προκαταβολής φόρου: Χρονοδιάγραμμα, '
            'οφέλη και ταμειακό κόστος για τις επιχειρήσεις',
        excerpt: 'Μια θεσμική στροφή επτά και πλέον δεκαετιών επιχειρεί η '
            'ελληνική φορολογική πολιτική. ' * 6,
        imageUrl: image ? Uri.parse('https://s.test/$id.jpg') : null,
      );

  Future<List<int>> pump(
    WidgetTester tester,
    FeedPageLayout layout,
    Size size,
    double textScale,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Material(
            child: StoryPage(layout: layout, onOpen: (a) => opened.add(a.id)),
          ),
        ),
      ),
    );
    return opened;
  }

  // The page area under the bottom bar: a small phone, a common one, and a
  // phone on its side.
  const sizes = [Size(360, 540), Size(412, 800), Size(740, 280)];

  for (final kind in pageRotation) {
    testWidgets('$kind fits every phone and text size, and opens each story',
        (tester) async {
      for (final size in sizes) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final items = [
            for (var i = 0; i < kind.size; i++)
              article(i, image: kind.pictures.contains(i) || i.isEven),
          ];
          final opened =
              await pump(tester, FeedPageLayout(kind, items), size, scale);
          expect(tester.takeException(), isNull, reason: '$size at $scale');
          for (final a in items) {
            await tester.tap(find.text(a.title));
          }
          expect(opened, [for (final a in items) a.id]);
        }
      }
    });
  }
}
