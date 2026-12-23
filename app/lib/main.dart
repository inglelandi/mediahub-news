import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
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
import 'ui/onboarding/role_step_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await Prefs.load(sources);
  final api = WpApi(http.Client());
  FirebaseAuth? auth;
  try {
    await Firebase.initializeApp();
    auth = FirebaseAuth.instance;
    await auth.setLanguageCode('el');
  } catch (e) {
    // No google-services.json yet (docs/release.md section 7): the account
    // rows show as unavailable and the rest of the app runs as before.
    debugPrint('Firebase not configured: $e');
  }
  runApp(
    MediahubApp(
      services: Services(
        api: api,
        prefs: prefs,
        topics: TopicRepository(api, sources),
        sources: sources,
        feedCache: FeedCache(await SharedPreferences.getInstance(), sources),
        auth: auth,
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
        // Greek only, whatever the phone's language: this also covers the
        // texts Flutter supplies itself, such as the copy and paste menu.
        locale: const Locale('el'),
        supportedLocales: const [Locale('el')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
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
            : RoleStepScreen(services: services),
      ),
    );
  }
}
