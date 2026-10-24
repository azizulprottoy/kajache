import 'package:flutter/material.dart';

import '../../models/category_response_model.dart';
import '../../../../shared/shimmers/category_shimmer.dart';
import '../../../../core/utils/responsive.dart';
import 'package:kaj_ache/shared/widgets/app_network_image.dart';

class CategoryGrid extends StatelessWidget {
  final List<CategoryModel> categories;
  final bool isLoading;
  final void Function(CategoryModel category) onCategoryTap;

  const CategoryGrid({
    super.key,
    required this.categories,
    required this.isLoading,
    required this.onCategoryTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isLoading && categories.isEmpty) {
      return const CategoryShimmer();
    }

    if (categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No categories available',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    // Fewer columns + a bigger image on tablets/desktops, instead of more
    // columns at the same image size (which keeps tiles dense but the
    // image itself still phone-sized).
    final imageSize = Responsive.responsiveValue(
      context,
      mobile: 60.0,
      tablet: 100.0,
      desktop: 130.0,
    );
    final iconSize = Responsive.responsiveValue(
      context,
      mobile: 34.0,
      tablet: 56.0,
      desktop: 72.0,
    );
    final crossAxisCount = Responsive.responsiveValue(
      context,
      mobile: 4,
      tablet: 5,
      desktop: 6,
    );

    // Image + padding/gap, plus room for two label lines at the current
    // text scale so long (e.g. Bangla) names never overflow.
    final labelLineHeight = MediaQuery.textScalerOf(context)
            .scale(theme.textTheme.labelSmall?.fontSize ?? 11) *
        1.2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 3,
        crossAxisSpacing: 15,
        mainAxisExtent: imageSize + 8 + labelLineHeight * 2,
      ),
      itemBuilder: (context, index) {
        final category = categories[index];

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onCategoryTap(category),
          child: Container(

            padding: const EdgeInsets.all(1),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (category.imageLink.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: AppNetworkImage(
                      category.imageLink,
                      width: imageSize,
                      height: imageSize,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.category_outlined,
                        color: colorScheme.primary,
                        size: iconSize,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.category_outlined,
                    color: colorScheme.primary,
                    size: iconSize,
                  ),
                const SizedBox(height: 2),
                Text(
                  category.localizedName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}