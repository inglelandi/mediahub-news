import 'package:material_ui/material_ui.dart';

import '../../data/topics.dart';
import '../../services.dart';
import '../theme.dart';

/// Flipboard's first-launch category picker: a grid of tiles, pick at least
/// three, then continue. Also used from Following to add or remove topics.
class TopicPickerScreen extends StatefulWidget {
  const TopicPickerScreen({super.key, required this.services, this.minimum = 3});

  final Services services;
  final int minimum;

  @override
  State<TopicPickerScreen> createState() => _TopicPickerScreenState();
}

class _TopicPickerScreenState extends State<TopicPickerScreen> {
  late final Future<List<MergedTopic>> _popular =
      widget.services.topics.popular();
  late final Set<String> _selected = {
    for (final t in widget.services.prefs.followed) t.key,
  };

  Future<void> _finish(List<MergedTopic> popular) async {
    final prefs = widget.services.prefs;
    final chosen = [
      for (final t in popular)
        if (_selected.contains(t.key)) t,
      // Topics followed from an article that are not among the popular ones.
      for (final t in prefs.followed)
        if (_selected.contains(t.key) && !popular.any((p) => p.key == t.key)) t,
    ];
    await prefs.setFollowed(chosen);
    await prefs.finishOnboarding();
    if (!mounted) return;
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final firstRun = !widget.services.prefs.onboarded;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
              child: Text(
                firstRun ? 'What interests you?' : 'Your topics',
                style: text.headlineMedium?.copyWith(fontSize: 29),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Pick at least ${widget.minimum} to continue',
                style: text.bodyMedium,
              ),
            ),
            Expanded(
              child: FutureBuilder<List<MergedTopic>>(
                future: _popular,
                builder: (context, snapshot) {
                  final popular = snapshot.data;
                  if (popular == null) {
                    return Center(
                      child: snapshot.hasError
                          ? Text('Couldn’t load topics: ${snapshot.error}')
                          : const CircularProgressIndicator(),
                    );
                  }
                  final count = _selected.length;
                  return Column(
                    children: [
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.35,
                          ),
                          itemCount: popular.length,
                          itemBuilder: (context, i) {
                            final topic = popular[i];
                            final selected = _selected.contains(topic.key);
                            return TopicTile(
                              topic: topic,
                              selected: selected,
                              onTap: () => setState(() => selected
                                  ? _selected.remove(topic.key)
                                  : _selected.add(topic.key)),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: count >= widget.minimum
                                ? () => _finish(popular)
                                : null,
                            child: Text(count >= widget.minimum
                                ? 'Continue'
                                : 'Pick ${widget.minimum - count} more'),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A coloured topic tile with the name, like Flipboard's category tiles
/// (photos come later, when topics have images).
class TopicTile extends StatelessWidget {
  const TopicTile({
    super.key,
    required this.topic,
    required this.onTap,
    this.selected = false,
  });

  final MergedTopic topic;
  final VoidCallback onTap;
  final bool selected;

  static const _palette = [
    Color(0xFF364055),
    Color(0xFF1F4E5F),
    Color(0xFF6B2D3C),
    Color(0xFF3C4F2F),
    Color(0xFF7A4B1F),
    Color(0xFF4A3B6B),
    Color(0xFF2F5D50),
    Color(0xFF5B3A29),
  ];

  @override
  Widget build(BuildContext context) {
    var hash = 0;
    for (final unit in topic.key.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    final color = _palette[hash % _palette.length];
    final label = Theme.of(context)
        .textTheme
        .headlineSmall
        ?.copyWith(color: Colors.white);
    // Material, not Ink: Ink paints on the Scaffold and ignores the grid's clip.
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            if (selected)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: MhColors.accent, width: 3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Text(
                topic.label,
                style: label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selected)
              const Positioned(
                top: 8,
                right: 8,
                child: Icon(Icons.check_circle, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}
