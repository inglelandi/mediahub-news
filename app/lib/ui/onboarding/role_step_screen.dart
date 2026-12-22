import 'package:material_ui/material_ui.dart';

import '../../data/preferences.dart';
import '../../services.dart';
import '../kit.dart';
import 'onboarding_header.dart';
import 'topic_picker_screen.dart';

/// Onboarding step 1: what describes the reader best. The role preselects
/// topics on the next step; Skip goes there with none preselected.
class RoleStepScreen extends StatefulWidget {
  const RoleStepScreen({super.key, required this.services});

  final Services services;

  @override
  State<RoleStepScreen> createState() => _RoleStepScreenState();
}

class _RoleStepScreenState extends State<RoleStepScreen> {
  late ReaderRole? _role = widget.services.prefs.role ?? ReaderRole.business;

  Future<void> _next(ReaderRole? role) async {
    await widget.services.prefs.setRole(role);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicPickerScreen(services: widget.services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BrandLogo(height: 24),
              ),
            ),
            OnboardingHeader(step: 1, onSkip: () => _next(null)),
            const StepTitle(
              'What describes you best?',
              subtitle: 'Your role preselects topics. Change them on the next '
                  'step or whenever you like.',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                children: [
                  for (final role in ReaderRole.values) ...[
                    ChoiceRow(
                      label: role.label,
                      description: role.description,
                      selected: role == _role,
                      onTap: () => setState(() => _role = role),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            StepFooter(label: 'Continue', onPressed: () => _next(_role)),
          ],
        ),
      ),
    );
  }
}
