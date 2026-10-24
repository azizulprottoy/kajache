import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../models/banner_response_model.dart';
import '../../../../core/utils/responsive.dart';
import 'package:kaj_ache/shared/widgets/app_network_image.dart';

class BannerSlider extends StatelessWidget {
  final List<AppBannerModel> banners;
  final int currentIndex;
  final PageController pageController;
  final ValueChanged<int> onPageChanged;

  const BannerSlider({
    super.key,
    required this.banners,
    required this.currentIndex,
    required this.pageController,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Height scales with width via an aspect ratio instead of a flat
    // pixel height, so wider (tablet/desktop) screens don't force
    // BoxFit.cover to crop more and more of the banner image.
    final bannerAspectRatio = Responsive.responsiveValue<double>(
      context,
      mobile: 328 / 180,
      tablet: 2.4,
      desktop: 3.0,
    );

    if (banners.isEmpty) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return Shimmer.fromColors(
        baseColor: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
        highlightColor: isDark ? Colors.grey.shade600 : Colors.grey.shade100,
        child: AspectRatio(
          aspectRatio: bannerAspectRatio,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        AspectRatio(
          aspectRatio: bannerAspectRatio,
          child: PageView.builder(
            controller: pageController,
            itemCount: banners.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              final banner = banners[index];

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: colorScheme.surfaceContainerLowest,
                  image: banner.imageUrl.isNotEmpty
                      ? DecorationImage(
                    image: appNetworkImageProvider(banner.imageUrl, width: 1080),
                    fit: BoxFit.contain,
                    onError: (_, __) {},
                    // colorFilter: ColorFilter.mode(
                    //   Colors.black.withOpacity(0.35),
                    //   BlendMode.darken,
                    // ),
                  )
                      : null,
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [


                  ],
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 10),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            banners.length,
                (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: currentIndex == index ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: currentIndex == index
                    ? colorScheme.primary
                    : colorScheme.primary.withOpacity(0.3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}