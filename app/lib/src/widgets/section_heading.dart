// Adapted from Tsumiru's browse_section_grid.dart.
// Copyright (c) 2022 Contributors to the Suwayomi project.
// Licensed under the Mozilla Public License 2.0; see LICENSE-MPL-2.0.

import 'package:material_ui/material_ui.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    required this.title,
    this.count,
    this.trailing,
    this.topPadding = 0,
    super.key,
  });

  final String title;
  final int? count;
  final Widget? trailing;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleText = Text(title, style: theme.textTheme.titleSmall);
    final padding = EdgeInsets.only(
      left: 4,
      right: 4,
      top: topPadding,
      bottom: 8,
    );

    if (count == null && trailing == null) {
      return Padding(padding: padding, child: titleText);
    }

    return Padding(
      padding: padding,
      child: Row(
        children: [
          titleText,
          if (count != null) ...[
            const SizedBox(width: 8),
            Text(
              '$count',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const Spacer(),
          trailing ?? const SizedBox.shrink(),
        ],
      ),
    );
  }
}
