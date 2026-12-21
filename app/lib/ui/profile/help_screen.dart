import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../sources.dart';

/// Kept equal to pubspec.yaml's version by test/help_screen_test.dart.
const appVersion = '1.0.0';

// shortcut: placeholders until the owner names the support address and
// publishes docs/store/privacy-policy.md; fill both before the store release.
const supportEmail = 'support@example.com';
final privacyPolicyUrl = Uri.parse('https://businessvoice.gr/mediahub-news-privacy/');

/// About, the four sources, contact and the privacy policy.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Future<void> _open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Mediahub News'),
            subtitle: Text('Version $appVersion'),
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Contact'),
            subtitle: Text(supportEmail),
            onTap: () => _open(Uri(scheme: 'mailto', path: supportEmail)),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            subtitle: const Text(
              'No account, no ads, no personal data collected. '
              'Your choices stay on your device.',
            ),
            onTap: () => _open(privacyPolicyUrl),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
            child: Text('Sources', style: text.titleSmall),
          ),
          for (final source in sources)
            ListTile(
              leading: const Icon(Icons.public),
              title: Text(source.name),
              subtitle: Text(source.host),
              onTap: () => _open(source.baseUrl),
            ),
        ],
      ),
    );
  }
}
