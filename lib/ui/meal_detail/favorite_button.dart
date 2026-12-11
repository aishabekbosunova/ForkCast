import 'package:flutter/material.dart';

import '../../core/extensions/context_extensions.dart';

/// The heart button. A tap plays a short "pop" (AnimationController +
/// ScaleTransition); the tooltip and the screen-reader label say what the
/// tap will do.
class FavoriteButton extends StatefulWidget {
  const FavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onPressed,
    this.style,
  });

  final bool isFavorite;
  final VoidCallback onPressed;
  final ButtonStyle? style;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1, end: 1.35), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 1), weight: 50),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPressed() {
    _controller.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.isFavorite
        ? 'Remove from favorites'
        : 'Add to favorites';
    return IconButton(
      tooltip: label,
      style: widget.style,
      onPressed: _onPressed,
      icon: ScaleTransition(
        scale: _scale,
        child: Icon(
          widget.isFavorite ? Icons.favorite : Icons.favorite_border,
          color: widget.isFavorite ? context.colors.primary : null,
          semanticLabel: label,
        ),
      ),
    );
  }
}
