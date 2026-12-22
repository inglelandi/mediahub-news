import 'package:material_ui/material_ui.dart';

import '../sources.dart';

/// The site's favicon (assets/sources/) on a white rounded square, white in
/// dark mode too since the letters are black.
class SourceMark extends StatelessWidget {
  const SourceMark(this.source, {super.key, this.size = 20});

  final Source source;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size / 5),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Image.asset(
        'assets/sources/${source.id}.png',
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// The favicons of several sites in a row, named for screen readers.
class SourceMarks extends StatelessWidget {
  const SourceMarks(this.sources, {super.key});

  final List<Source> sources;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final source in sources)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Semantics(
              label: source.name,
              child: SourceMark(source, size: 18),
            ),
          ),
      ],
    );
  }
}
