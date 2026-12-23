import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../services.dart';
import '../feed/feed_screen.dart';
import '../kit.dart';
import '../profile/profile_screen.dart';
import '../saved/saved_screen.dart';
import '../sections/sections_screen.dart';

/// Bottom bar with Home (For You), Sections (Following and Explore), Saved
/// and Profile: a light bar with a hairline above and an accent mark over
/// the active tab, as on the design canvas.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.services});

  final Services services;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final prefs = widget.services.prefs;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          ListenableBuilder(
            listenable: prefs,
            builder: (context, _) {
              final followed = prefs.followed;
              final sort = prefs.feedSort;
              // A new key when the order, the followed topics or the enabled
              // sites change rebuilds the feed.
              final key = [
                sort.name,
                for (final t in followed) t.key,
                for (final s in widget.services.enabledSources) s.id,
              ].join('|');
              return SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Segmented<FeedSort>(
                        options: {for (final s in FeedSort.values) s: s.label},
                        selected: sort,
                        onChanged: prefs.setFeedSort,
                      ),
                    ),
                    Expanded(
                      child: FeedScreen(
                        key: ValueKey(key),
                        services: widget.services,
                        query: FeedQuery.forYou(followed, sort: sort),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SectionsScreen(services: widget.services),
          SavedScreen(services: widget.services),
          ProfileScreen(services: widget.services),
        ],
      ),
      bottomNavigationBar: _NavBar(
        index: _index,
        onSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (Icons.home_outlined, 'Αρχική'),
    (Icons.grid_view_outlined, 'Ενότητες'),
    (Icons.bookmark_outline, 'Βιβλιοθήκη'),
    (Icons.person_outline, 'Προφίλ'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: _Tab(
                    icon: _tabs[i].$1,
                    label: _tabs[i].$2,
                    active: i == index,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = active ? scheme.onSurface : scheme.outline;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                width: 3,
                color: active ? scheme.primary : Colors.transparent,
              ),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color: color,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
