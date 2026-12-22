import 'package:material_ui/material_ui.dart';

import '../../data/preferences.dart';
import '../../services.dart';
import '../kit.dart';
import '../onboarding/topic_picker_screen.dart';
import 'account_rows.dart';
import 'help_screen.dart';

/// My topics, account (Firebase Auth, docs/adr/0003), appearance, text size
/// and help, as cards on a soft ground.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.services});

  final Services services;

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? scheme.surface : scheme.surfaceContainer,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: prefs,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ScreenTitle('Profile', trailing: BrandLogo()),
                    const SizedBox(height: 4),
                    Text(
                      'Settings are kept on this device.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              SettingsCard(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'My topics',
                          style: text.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                TopicPickerScreen(services: services),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Text(
                            'Edit',
                            style: text.bodySmall?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (prefs.followed.isEmpty)
                    Text('No topics yet', style: text.labelMedium)
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final topic in prefs.followed)
                          Container(
                            constraints: const BoxConstraints(minHeight: 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.onSurface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              topic.label,
                              style: text.bodySmall?.copyWith(
                                height: 1.2,
                                color: scheme.surface,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
              const SectionLabel('Account'),
              SettingsCard(children: [AccountRows(auth: services.auth)]),
              const SectionLabel('Reading'),
              SettingsCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                children: [
                  Text('Appearance', style: text.titleMedium),
                  const SizedBox(height: 8),
                  Segmented<ThemeMode>(
                    options: const {
                      ThemeMode.system: 'System',
                      ThemeMode.light: 'Light',
                      ThemeMode.dark: 'Dark',
                    },
                    selected: prefs.themeMode,
                    onChanged: prefs.setThemeMode,
                  ),
                  const SizedBox(height: 14),
                  Divider(height: 1, color: scheme.outlineVariant),
                  const SizedBox(height: 12),
                  Text('Text size', style: text.titleMedium),
                  Row(
                    children: [
                      Text('A', style: text.bodyLarge?.copyWith(fontSize: 13)),
                      Expanded(
                        child: Slider(
                          value: prefs.textSize.index.toDouble(),
                          max: (TextSize.values.length - 1).toDouble(),
                          divisions: TextSize.values.length - 1,
                          label: prefs.textSize.label,
                          activeColor: scheme.primary,
                          onChanged: (v) =>
                              prefs.setTextSize(TextSize.values[v.round()]),
                        ),
                      ),
                      Text('A', style: text.bodyLarge?.copyWith(fontSize: 22)),
                    ],
                  ),
                ],
              ),
              const SectionLabel('About'),
              SettingsCard(
                children: [
                  SettingsRow(
                    title: 'Help',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const HelpScreen()),
                    ),
                  ),
                  const SettingsRow(title: 'Version', value: appVersion, last: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
