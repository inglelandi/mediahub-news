import 'package:material_ui/material_ui.dart';

import '../../data/preferences.dart';
import '../../services.dart';
import 'account_rows.dart';
import 'help_screen.dart';

/// Account (Firebase Auth, docs/adr/0003), appearance, text size and help.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.services});

  final Services services;

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: ListenableBuilder(
        listenable: prefs,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            AccountRows(auth: services.auth),
            const Divider(height: 24),
            _Setting(
              title: 'Appearance',
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('System')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                ],
                selected: {prefs.themeMode},
                onSelectionChanged: (s) => prefs.setThemeMode(s.single),
              ),
            ),
            _Setting(
              title: 'Text size',
              child: SegmentedButton<TextSize>(
                showSelectedIcon: false,
                segments: [
                  for (final size in TextSize.values)
                    ButtonSegment(value: size, label: Text(size.label)),
                ],
                selected: {prefs.textSize},
                onSelectionChanged: (s) => prefs.setTextSize(s.single),
              ),
            ),
            const Divider(height: 24),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Help'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const HelpScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: child),
        ],
      ),
    );
  }
}
