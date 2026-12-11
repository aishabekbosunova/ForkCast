import 'package:flutter/material.dart';

import '../../core/extensions/context_extensions.dart';

/// Five tappable stars. A screen reader hears "Rating 4 of 5" and can
/// change it with the increase / decrease gestures.
class RatingInput extends StatelessWidget {
  const RatingInput({super.key, required this.value, required this.onChanged});

  /// 0 when not rated yet, otherwise 1..5.
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Rating',
      value: value == 0 ? 'not rated' : '$value of 5',
      increasedValue: value < 5 ? '${value + 1} of 5' : null,
      decreasedValue: value > 1 ? '${value - 1} of 5' : null,
      onIncrease: value < 5 ? () => onChanged(value + 1) : null,
      onDecrease: value > 1 ? () => onChanged(value - 1) : null,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                iconSize: 36,
                tooltip: 'Rate $star of 5',
                onPressed: () => onChanged(star),
                icon: Icon(
                  star <= value
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: star <= value
                      ? context.colors.primary
                      : context.colors.outline,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
