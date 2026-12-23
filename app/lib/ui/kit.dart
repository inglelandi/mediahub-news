import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/preferences.dart' show foldGreek;
import '../data/topics.dart';
import 'feed/article_card.dart';
import 'source_mark.dart';

export 'source_mark.dart';

/// Shared pieces of the 2026-12-21 design canvas: screen title, section
/// header, pills, search field, list row, settings card and segmented control.
/// The For You feed (lib/ui/feed) keeps its own look and uses none of these.

/// 32 sp screen title.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final title = Text(text, style: Theme.of(context).textTheme.displaySmall);
    if (trailing == null) return title;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [Expanded(child: title), trailing!],
    );
  }
}

/// The MEDIAHUB wordmark; the letters turn light in dark mode.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 20});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      isDark ? 'assets/brand/logo-dark.png' : 'assets/brand/logo.png',
      height: height,
      semanticLabel: 'Mediahub',
    );
  }
}

/// Upper-case, tracked 12 sp section header.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.padding});

  final String text;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(32, 22, 32, 8),
      child: Text(
        // Greek capitals carry no accents.
        foldGreek(text).toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge,
      ),
    );
  }
}

/// Round-ended button: ink on light when [filled], otherwise the soft fill.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.height = 36,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = filled ? scheme.surface : scheme.onSurface;
    return Material(
      color: filled ? scheme.onSurface : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: height >= 40 ? 14 : 13,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-width 52 dp primary action, ink on light; muted when disabled.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return Material(
      color: enabled ? scheme.onSurface : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: enabled ? scheme.surface : scheme.outline,
                ),
          ),
        ),
      ),
    );
  }
}

/// 44 dp search field on the soft fill.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSubmitted,
    this.onChanged,
    this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<String>? onChanged;

  /// Shown as a clear button when not null.
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w400,
        );
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              onChanged: onChanged,
              style: style,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: style?.copyWith(color: scheme.onSurfaceVariant),
                isCollapsed: true,
                border: InputBorder.none,
              ),
            ),
          ),
          if (onClear != null)
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              visualDensity: VisualDensity.compact,
              onPressed: onClear,
            ),
        ],
      ),
    );
  }
}

/// A story in a list: source line, 17 sp title, meta, and a square thumbnail
/// on the right (84 dp) or, with [leadingThumb], on the left (72 dp).
class StoryRow extends StatelessWidget {
  const StoryRow({
    super.key,
    required this.article,
    required this.onTap,
    this.meta,
    this.leadingThumb = false,
  });

  final Article article;
  final VoidCallback onTap;

  /// Replaces the relative time under the title.
  final Widget? meta;
  final bool leadingThumb;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final category = article.categories
        .where((c) => !isBlockedTopic(c.name))
        .firstOrNull
        ?.name;
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: leadingThumb ? 72 : 84,
        height: leadingThumb ? 72 : 84,
        child: ArticleImage(article: article),
      ),
    );
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SourceMark(article.source),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                article.source.name,
                style: text.labelMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: text.titleMedium?.color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (category != null && !leadingThumb)
              Flexible(
                child: Text(
                  ' · $category',
                  style: text.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          article.title,
          style: leadingThumb
              ? text.titleLarge?.copyWith(fontSize: 16)
              : text.titleLarge,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        meta ?? Text(timeAgo(article.date), style: text.labelMedium),
      ],
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leadingThumb) ...[thumb, const SizedBox(width: 12)],
            Expanded(child: column),
            if (!leadingThumb) ...[const SizedBox(width: 12), thumb],
          ],
        ),
      ),
    );
  }
}

/// Topic chip: 34 dp pill on the soft fill.
class TopicChip extends StatelessWidget {
  const TopicChip({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) =>
      PillButton(label: label, onPressed: onPressed, height: 34);
}

/// White card with 16 dp corners on the Profile's soft ground.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// 52 dp row inside a SettingsCard: title, optional subtitle, trailing value
/// or chevron; a hairline below unless [last].
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.leading,
    this.onTap,
    this.last = false,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget? leading;
  final VoidCallback? onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: last
            ? null
            : BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: scheme.outlineVariant),
                ),
              ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  if (subtitle != null)
                    Text(subtitle!, style: text.labelMedium),
                ],
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: text.titleMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, size: 18, color: scheme.outline),
            ],
          ],
        ),
      ),
    );
  }
}

/// Segmented control on the soft fill: the chosen segment is raised white.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final entry in options.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: entry.key == selected,
                child: Material(
                  color: entry.key == selected
                      ? scheme.surfaceContainerHighest
                      : Colors.transparent,
                  elevation: entry.key == selected ? 1 : 0,
                  shadowColor: Colors.black26,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    onTap: () => onChanged(entry.key),
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        entry.value,
                        textAlign: TextAlign.center,
                        style: text.titleMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: entry.key == selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: entry.key == selected
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Back chevron in a 44 dp target, flush with the 20 dp content margin.
class BackChevron extends StatelessWidget {
  const BackChevron({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Πίσω',
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      icon: const Icon(Icons.arrow_back_ios_new, size: 22),
      color: Theme.of(context).colorScheme.onSurface,
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}
