import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../extensions/context_extensions.dart';

/// Widget tests set this to false, so no test touches the network.
final networkImagesEnabledProvider = Provider<bool>((ref) => true);

/// Every network image in the app: cached on disk, with a placeholder while
/// loading and an error widget when the image cannot be loaded (class 20).
class MealImage extends ConsumerWidget {
  const MealImage({
    super.key,
    required this.url,
    required this.semanticLabel,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  final String? url;

  /// For screen readers, e.g. "Photo of Teriyaki Chicken". Empty for a
  /// decorative image whose text is right next to it: screen readers skip it.
  final String semanticLabel;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = this.url;
    final Widget child;
    if (url == null ||
        url.isEmpty ||
        !ref.watch(networkImagesEnabledProvider)) {
      child = _Placeholder(width: width, height: height);
    } else {
      child = CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        width: width,
        height: height,
        fadeInDuration: const Duration(milliseconds: 200),
        placeholder: (_, _) => _Placeholder(width: width, height: height),
        errorWidget: (_, _, _) =>
            _Placeholder(width: width, height: height, broken: true),
      );
    }
    if (semanticLabel.isEmpty) return ExcludeSemantics(child: child);
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: child,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.width, this.height, this.broken = false});

  final double? width;
  final double? height;
  final bool broken;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: context.colors.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        broken ? Icons.broken_image_outlined : Icons.restaurant,
        color: context.colors.outline,
      ),
    );
  }
}
