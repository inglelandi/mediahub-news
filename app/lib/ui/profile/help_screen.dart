import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../sources.dart';
import '../kit.dart';

/// Kept equal to pubspec.yaml's version by test/help_screen_test.dart.
const appVersion = '1.0.0';

// shortcut: placeholders until the owner names the support address and
// publishes docs/store/privacy-policy.md; fill both before the store release.
const supportEmail = 'support@example.com';
final privacyPolicyUrl = Uri.parse('https://businessvoice.gr/mediahub-news-privacy/');

/// About, contact and the privacy policy, then the four sources.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Future<void> _open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? scheme.surface : scheme.surfaceContainer,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(10, 4, 20, 0),
              child: Align(alignment: Alignment.centerLeft, child: BackChevron()),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: ScreenTitle('Help'),
            ),
            SettingsCard(
              children: [
                const SettingsRow(
                  title: 'Mediahub News',
                  subtitle: 'Version $appVersion',
                ),
                SettingsRow(
                  title: 'Contact',
                  subtitle: supportEmail,
                  onTap: () => _open(Uri(scheme: 'mailto', path: supportEmail)),
                ),
                SettingsRow(
                  title: 'Privacy policy',
                  subtitle: 'No ads, no tracking. Your choices stay on your device.',
                  onTap: () => _open(privacyPolicyUrl),
                  last: true,
                ),
              ],
            ),
            const SectionLabel('Sources'),
            SettingsCard(
              children: [
                for (final (i, source) in sources.indexed)
                  SettingsRow(
                    leading: SourceMark(source, size: 28),
                    title: source.name,
                    subtitle: source.host,
                    onTap: () => _open(source.baseUrl),
                    last: i == sources.length - 1,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
