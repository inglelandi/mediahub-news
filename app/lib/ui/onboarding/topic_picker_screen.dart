import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/topics.dart';
import '../../services.dart';
import '../../sources.dart';
import '../kit.dart';
import '../theme.dart';
import 'onboarding_header.dart';
import 'sources_step_screen.dart';

/// Flipboard's first-launch category picker: a grid of tiles, pick at least
/// three, then continue. Step 2 of the onboarding, where the chosen role
/// preselects topics; also used from Following and Profile to add or remove
/// topics.
class TopicPickerScreen extends StatefulWidget {
  const TopicPickerScreen({super.key, required this.services, this.minimum = 3});

  final Services services;
  final int minimum;

  @override
  State<TopicPickerScreen> createState() => _TopicPickerScreenState();
}

class _TopicPickerScreenState extends State<TopicPickerScreen> {
  late final Future<List<MergedTopic>> _popular = _loadPopular();
  late final Set<String> _selected = {
    for (final t in widget.services.prefs.followed) t.key,
  };

  bool get _firstRun => !widget.services.prefs.onboarded;

  Future<List<MergedTopic>> _loadPopular() async {
    final popular = await widget.services.topics.popular();
    final role = widget.services.prefs.role;
    if (_firstRun && _selected.isEmpty && role != null) {
      _selected.addAll([
        for (final t in popular)
          if (role.matches(t.name)) t.key,
      ]);
    }
    return popular;
  }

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
    if (!mounted) return;
    if (_firstRun) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SourcesStepScreen(services: widget.services),
        ),
      );
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final firstRun = _firstRun;
    final role = widget.services.prefs.role;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (firstRun) const OnboardingHeader(step: 2),
            Padding(
              padding: EdgeInsets.fromLTRB(20, firstRun ? 24 : 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    firstRun ? 'Διάλεξε θέματα' : 'Τα θέματά σου',
                    style: text.displaySmall?.copyWith(fontSize: 30),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    firstRun && role != null
                        ? 'Προεπιλέξαμε θέματα για «${role.label}». '
                            'Κράτα τουλάχιστον ${widget.minimum}.'
                        : 'Διάλεξε τουλάχιστον ${widget.minimum} για να συνεχίσεις',
                    style: text.bodySmall?.copyWith(fontSize: 15),
                  ),
                ],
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
                          ? const Text('Τα θέματα δεν φορτώθηκαν. Δοκίμασε ξανά.')
                          : const CircularProgressIndicator(),
                    );
                  }
                  final count = _selected.length;
                  final enough = count >= widget.minimum;
                  return Column(
                    children: [
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.all(20),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.35,
                          ),
                          itemCount: popular.length,
                          itemBuilder: (context, i) {
                            final topic = popular[i];
                            final selected = _selected.contains(topic.key);
                            return TopicTile(
                              topic: topic,
                              image: widget.services.topics.latestImage(topic),
                              selected: selected,
                              onTap: () => setState(() => selected
                                  ? _selected.remove(topic.key)
                                  : _selected.add(topic.key)),
                            );
                          },
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: Theme.of(context).colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                        child: PrimaryButton(
                          label: enough
                              ? 'Συνέχεια · $count θέματα'
                              : 'Διάλεξε ακόμη ${widget.minimum - count}',
                          onPressed: enough ? () => _finish(popular) : null,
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

/// A topic tile with the name over the latest post's image, like Flipboard's
/// category tiles, in the canvas's 14 dp card with a sites line under the
/// name; a colour picked from the name until the image loads.
class TopicTile extends StatelessWidget {
  const TopicTile({
    super.key,
    required this.topic,
    required this.onTap,
    this.image,
    this.selected = false,
    this.sources,
    this.onFollow,
  });

  final MergedTopic topic;
  final VoidCallback onTap;

  /// Resolves to the featured image of the topic's newest post, or null.
  final Future<Uri?>? image;
  final bool selected;

  /// Shown as favicons in place of the "N sites" line.
  final List<Source>? sources;

  /// Adds a Follow button in the corner, ticked when [selected].
  final VoidCallback? onFollow;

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
    final text = Theme.of(context).textTheme;
    final sites = topic.siteCount == 1 ? '1 site' : '${topic.siteCount} sites';
    // Material, not Ink: Ink paints on the Scaffold and ignores the grid's clip.
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<Uri?>(
              future: image,
              builder: (context, snapshot) {
                final url = snapshot.data;
                if (url == null) return const SizedBox.shrink();
                return CachedNetworkImage(
                  imageUrl: url.toString(),
                  fit: BoxFit.cover,
                  fadeInDuration: const Duration(milliseconds: 150),
                  errorWidget: (_, _, _) => const SizedBox.shrink(),
                );
              },
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xBB000000)],
                ),
              ),
            ),
            if (selected)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: MhColors.highlight, width: 2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    topic.label,
                    style: text.titleLarge?.copyWith(color: Colors.white),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: sources == null ? 2 : 6),
                  if (sources case final sources?)
                    SourceMarks(sources)
                  else
                    Text(
                      sites,
                      style: text.labelMedium?.copyWith(color: Colors.white70),
                    ),
                ],
              ),
            ),
            if (onFollow != null)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  tooltip: selected ? 'Ακολουθείς' : 'Ακολούθησε',
                  isSelected: selected,
                  icon: Icon(
                    selected ? Icons.check_circle : Icons.add_circle_outline,
                    color: selected ? MhColors.highlight : Colors.white,
                    shadows: const [Shadow(blurRadius: 6)],
                  ),
                  onPressed: onFollow,
                ),
              )
            else if (selected)
              const Positioned(
                top: 10,
                right: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check_circle, color: MhColors.highlight),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
