import "package:expenzo/base/widget_utils.dart";
import "package:flutter/material.dart";

/// Lays [children] out two per row, each row as tall as its taller child.
///
/// A replacement for a shrink-wrapped two-column GridView with a fixed
/// aspect ratio: cells grow with the system font size instead of clipping,
/// and cards in one row still line up.
class TwoColumnRows extends StatelessWidget {
  const TwoColumnRows({
    super.key,
    required this.children,
    this.spacing = 15,
    this.runSpacing = 15,
  });

  final List<Widget> children;

  /// Gap between the two cells, in mockup pixels.
  final double spacing;

  /// Gap between rows, in mockup pixels.
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i += 2) ...[
          if (i > 0) getVerSpace(runSpacing),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: children[i]),
                getHorSpace(spacing),
                Expanded(
                  child: i + 1 < children.length
                      ? children[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
