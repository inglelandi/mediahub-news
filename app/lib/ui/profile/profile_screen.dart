import 'package:material_ui/material_ui.dart';

import '../../data/preferences.dart';
import '../../data/topics.dart';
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
                    const ScreenTitle('Προφίλ', trailing: BrandLogo()),
                    const SizedBox(height: 4),
                    Text(
                      'Οι ρυθμίσεις αποθηκεύονται σε αυτή τη συσκευή.',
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
                          'Τα θέματά μου',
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
                            'Επεξεργασία',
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
                    Text('Δεν ακολουθείς θέματα ακόμη', style: text.labelMedium)
                  else
                    FollowedTopics(topics: prefs.followed),
                ],
              ),
              const SectionLabel('Λογαριασμός'),
              SettingsCard(children: [AccountRows(auth: services.auth)]),
              const SectionLabel('Ανάγνωση'),
              SettingsCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                children: [
                  Text('Εμφάνιση', style: text.titleMedium),
                  const SizedBox(height: 8),
                  Segmented<ThemeMode>(
                    options: const {
                      ThemeMode.system: 'Αυτόματη',
                      ThemeMode.light: 'Φωτεινή',
                      ThemeMode.dark: 'Σκούρα',
                    },
                    selected: prefs.themeMode,
                    onChanged: prefs.setThemeMode,
                  ),
                  const SizedBox(height: 14),
                  Divider(height: 1, color: scheme.outlineVariant),
                  const SizedBox(height: 12),
                  Text('Μέγεθος κειμένου', style: text.titleMedium),
                  Row(
                    children: [
                      Text('Α', style: text.bodyLarge?.copyWith(fontSize: 13)),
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
                      Text('Α', style: text.bodyLarge?.copyWith(fontSize: 22)),
                    ],
                  ),
                ],
              ),
              const SectionLabel('Σχετικά'),
              SettingsCard(
                children: [
                  SettingsRow(
                    title: 'Βοήθεια',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const HelpScreen()),
                    ),
                  ),
                  const SettingsRow(title: 'Έκδοση', value: appVersion, last: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The followed topics as chips: the first [collapsedCount], then a "+N" chip
/// that shows the rest. The Profile tab stays alive in the background, so an
/// open list also gets a chip that closes it.
class FollowedTopics extends StatefulWidget {
  const FollowedTopics({super.key, required this.topics});

  static const collapsedCount = 5;

  final List<MergedTopic> topics;

  @override
  State<FollowedTopics> createState() => _FollowedTopicsState();
}

class _FollowedTopicsState extends State<FollowedTopics> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final topics = widget.topics;
    final hidden = topics.length - FollowedTopics.collapsedCount;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final topic in _expanded
            ? topics
            : topics.take(FollowedTopics.collapsedCount))
          _ProfileChip(topic.label),
        if (hidden > 0)
          _ProfileChip(
            _expanded ? 'Λιγότερα' : '+$hidden',
            onTap: () => setState(() => _expanded = !_expanded),
          ),
      ],
    );
  }
}

/// A topic, filled; or with [onTap] an action, outlined.
class _ProfileChip extends StatelessWidget {
  const _ProfileChip(this.label, {this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isAction = onTap != null;
    return Material(
      color: isAction ? Colors.transparent : scheme.onSurface,
      shape: StadiumBorder(
        side: isAction ? BorderSide(color: scheme.outline) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  height: 1.2,
                  color: isAction ? scheme.onSurface : scheme.surface,
                ),
          ),
        ),
      ),
    );
  }
}
