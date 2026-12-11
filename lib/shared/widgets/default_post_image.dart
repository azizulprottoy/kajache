import 'package:flutter/material.dart';

/// Photo shown for recruitment / instant service posts, and categories, that
/// have no image of their own (or whose image fails to load).
const String kDefaultPostImage = 'assets/images/default_post.webp';

class DefaultPostImage extends StatelessWidget {
  final double? width;
  final double? height;

  const DefaultPostImage({super.key, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    return Image.asset(
      kDefaultPostImage,
      width: width,
      height: height,
      fit: BoxFit.cover,
      // Decode at display size; the asset is 640px wide
      cacheWidth: (width != null && width!.isFinite) ? (width! * dpr).round() : null,
    );
  }
}
