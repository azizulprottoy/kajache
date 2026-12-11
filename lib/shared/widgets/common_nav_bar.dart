import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Bottom navigation in the brand colours: a dark green bar with white
/// icons, and a raised round Home button in the middle that turns the
/// logo's yellow when Home is open.
class CommonBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final bool isServiceProvider;
  final ValueChanged<int> onTap;

  const CommonBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.isServiceProvider,
  });

  /// Yellow from the logo (also used by the home vehicle cards).
  static const brandYellow = Color(0xFFFBC40F);

  static const _barHeight = 62.0;
  static const _homeSize = 60.0;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final homeSelected = currentIndex == 1;
    // The ring around Home matches the page behind the bar, so the button
    // looks like it sits in a notch.
    final pageColor = Theme.of(context).scaffoldBackgroundColor;

    return SizedBox(
      height: _barHeight + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: _barHeight + bottomInset,
            padding: EdgeInsets.only(bottom: bottomInset),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    selectedIcon: isServiceProvider
                        ? Icons.bar_chart_rounded
                        : Icons.design_services,
                    unselectedIcon: isServiceProvider
                        ? Icons.bar_chart_outlined
                        : Icons.design_services_outlined,
                    isSelected: currentIndex == 0,
                    onTap: () => onTap(0),
                  ),
                ),
                // Room for the Home button
                const SizedBox(width: _homeSize + 24),
                Expanded(
                  child: _NavItem(
                    selectedIcon: Icons.person,
                    unselectedIcon: Icons.person_outline,
                    isSelected: currentIndex == 2,
                    onTap: () => onTap(2),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: -24,
            child: GestureDetector(
              onTap: () => onTap(1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: _homeSize,
                height: _homeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: homeSelected ? brandYellow : Colors.white,
                  border: Border.all(color: pageColor, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  homeSelected ? Icons.home_rounded : Icons.home_outlined,
                  size: 28,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData selectedIcon;
  final IconData unselectedIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.selectedIcon,
    required this.unselectedIcon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 32,
      highlightColor: Colors.transparent,
      splashColor: Colors.white24,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSelected ? selectedIcon : unselectedIcon,
            size: 28,
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 5),
          // Yellow dot under the selected tab
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isSelected ? 6 : 0,
            height: 6,
            decoration: const BoxDecoration(
              color: CommonBottomNavBar.brandYellow,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
