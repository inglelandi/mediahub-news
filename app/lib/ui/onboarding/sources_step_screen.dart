import 'package:material_ui/material_ui.dart';

import '../../data/preferences.dart';
import '../../services.dart';
import '../home/home_shell.dart';
import '../kit.dart';
import '../theme.dart';
import 'onboarding_header.dart';

/// Onboarding step 3: which of the four sites to read, and the notification
/// choice. Start (or Skip) saves the choices and opens the app.
class SourcesStepScreen extends StatefulWidget {
  const SourcesStepScreen({super.key, required this.services});

  final Services services;

  @override
  State<SourcesStepScreen> createState() => _SourcesStepScreenState();
}

class _SourcesStepScreenState extends State<SourcesStepScreen> {
  late final Set<String> _enabled = {
    for (final s in widget.services.enabledSources) s.id,
  };
  late NotificationChoice _notifications = widget.services.prefs.notifications;

  Future<void> _start({bool save = true}) async {
    final prefs = widget.services.prefs;
    if (save) {
      await prefs.setEnabledSources(_enabled);
      await prefs.setNotifications(_notifications);
    }
    await prefs.finishOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => HomeShell(services: widget.services),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnboardingHeader(step: 3, onSkip: () => _start(save: false)),
            const StepTitle(
              'Πηγές και ειδοποιήσεις',
              subtitle: 'Διαβάζεις και τα 4 sites του ομίλου σε ένα σημείο. '
                  'Κλείσε όποιο δεν θέλεις.',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  for (final source in widget.services.sources)
                    Container(
                      constraints: const BoxConstraints(minHeight: 60),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: scheme.outlineVariant),
                        ),
                      ),
                      child: Row(
                        children: [
                          SourceMark(source, size: 32),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(source.name, style: text.titleMedium),
                                Text(source.description, style: text.labelMedium),
                              ],
                            ),
                          ),
                          Switch(
                            value: _enabled.contains(source.id),
                            activeThumbColor: MhColors.highlight,
                            activeTrackColor: scheme.onSurface,
                            // The feeds need at least one site.
                            onChanged: _enabled.length == 1 &&
                                    _enabled.contains(source.id)
                                ? null
                                : (on) => setState(() => on
                                    ? _enabled.add(source.id)
                                    : _enabled.remove(source.id)),
                          ),
                        ],
                      ),
                    ),
                  const SectionLabel(
                    'Ειδοποιήσεις',
                    padding: EdgeInsets.fromLTRB(0, 24, 0, 10),
                  ),
                  for (final choice in NotificationChoice.values) ...[
                    ChoiceRow(
                      label: choice.label,
                      description: choice.description,
                      selected: choice == _notifications,
                      onTap: () => setState(() => _notifications = choice),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Η εφαρμογή δεν στέλνει ακόμη ειδοποιήσεις. Κρατάμε την '
                      'επιλογή σου για τότε που θα στέλνει.',
                      style: text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            StepFooter(label: 'Ξεκίνα', onPressed: _start),
          ],
        ),
      ),
    );
  }
}
