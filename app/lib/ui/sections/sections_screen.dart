import 'package:material_ui/material_ui.dart';

import '../../services.dart';
import '../explore/explore_screen.dart';
import '../following/following_screen.dart';
import '../kit.dart';

/// The canvas's "Sections" tab: Following and Explore as two segments of one
/// screen. Both stay alive, so a search survives switching segments.
class SectionsScreen extends StatefulWidget {
  const SectionsScreen({super.key, required this.services});

  final Services services;

  @override
  State<SectionsScreen> createState() => _SectionsScreenState();
}

class _SectionsScreenState extends State<SectionsScreen> {
  var _segment = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: ScreenTitle('Sections'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Segmented<int>(
                options: const {0: 'Following', 1: 'Explore'},
                selected: _segment,
                onChanged: (i) => setState(() => _segment = i),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _segment,
                children: [
                  FollowingScreen(services: widget.services, embedded: true),
                  ExploreScreen(services: widget.services, embedded: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
