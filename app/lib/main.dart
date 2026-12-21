import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/feed_cache.dart';
import 'data/preferences.dart';
import 'data/topics.dart';
import 'data/wp_api.dart';
import 'services.dart';
import 'sources.dart';
import 'ui/home/home_shell.dart';
import 'ui/onboarding/topic_picker_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await Prefs.load(sources);
  final api = WpApi(http.Client());
  runApp(
    MediahubApp(
      services: Services(
        api: api,
        prefs: prefs,
        topics: TopicRepository(api, sources),
        sources: sources,
        feedCache: FeedCache(await SharedPreferences.getInstance(), sources),
      ),
    ),
  );
}

class MediahubApp extends StatelessWidget {
  const MediahubApp({super.key, required this.services});

  final Services services;

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) => MaterialApp(
        title: 'Mediahub News',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: prefs.themeMode,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(
                mq.textScaler.scale(1) * prefs.textSize.factor,
              ),
            ),
            child: child!,
          );
        },
        home: prefs.onboarded
            ? HomeShell(services: services)
            : TopicPickerScreen(services: services),
      ),
    );
  }
}
