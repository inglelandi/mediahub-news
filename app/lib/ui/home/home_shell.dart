import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../services.dart';
import '../explore/explore_screen.dart';
import '../feed/feed_screen.dart';
import '../following/following_screen.dart';
import '../profile/profile_screen.dart';
import '../saved/saved_screen.dart';
import '../theme.dart';

/// Bottom bar with Home (For You), Explore, Following, Saved and Profile,
/// dark like Flipboard's.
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
              // A new key when the followed set changes rebuilds the feed.
              return FeedScreen(
                key: ValueKey(followed.map((t) => t.key).join('|')),
                services: widget.services,
                query: FeedQuery.forYou(followed),
              );
            },
          ),
          ExploreScreen(services: widget.services),
          FollowingScreen(services: widget.services),
          SavedScreen(services: widget.services),
          ProfileScreen(services: widget.services),
        ],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: const NavigationBarThemeData(
          backgroundColor: MhColors.dark,
          indicatorColor: Colors.white24,
          iconTheme: WidgetStatePropertyAll(IconThemeData(color: Colors.white)),
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.search),
              selectedIcon: Icon(Icons.search),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view),
              label: 'Following',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_outline),
              selectedIcon: Icon(Icons.bookmark),
              label: 'Saved',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
