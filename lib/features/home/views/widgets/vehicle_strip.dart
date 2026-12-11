import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/context_extension.dart';
import '../../../../core/utils/money_format.dart';
import '../../../../core/utils/safe_links.dart';
import '../../../../core/utils/translation_keys.dart';
import '../../../../shared/widgets/app_network_image.dart';
import '../../controllers/home_controller.dart';
import '../../models/services_response_model.dart';
import 'section_header.dart';

/// Vehicle rental strip (van, truck, ambulance), matching the website's
/// home section, as three compact photo cards in one row: title, price
/// and a Book button over a dark fade. Renders nothing when there are no vehicle
/// services.
class VehicleStrip extends StatelessWidget {
  final List<ServiceModel> services;
  final ValueChanged<ServiceModel> onServiceTap;

  const VehicleStrip({
    super.key,
    required this.services,
    required this.onServiceTap,
  });

  /// Price highlight over the photos (the logo's yellow); the photos are
  /// always darkened, so it reads the same in light and dark themes.
  static const yellow = Color(0xFFFBC40F);
  // Same support number as the website footer
  static const supportPhone = '+8801309403219';

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();

    // Card colours from the theme, so the section follows light/dark mode
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.fromLTRB(12, 14, 0, 12),
      decoration: BoxDecoration(
        color: context.customColors.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.colors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SectionHeader(title: TKeys.vehiclesTitle.tr),
          ),
          const SizedBox(height: 12),
          // Three compact cards side by side (van, truck, ambulance), so all
          // of them are visible without scrolling.
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: services.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                mainAxisExtent: _VehicleCard.height,
              ),
              itemBuilder: (_, i) => _VehicleCard(
                service: services[i],
                onTap: () => onServiceTap(services[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final ServiceModel service;
  final VoidCallback onTap;

  const _VehicleCard({required this.service, required this.onTap});

  /// Card height; small enough that three fit side by side on a phone.
  static const double height = 190;

  static const _icons = [Icons.pedal_bike, Icons.local_shipping, Icons.emergency];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final kind = HomeController.vehicleKindIndex(service);
    final isAmbulance = kind == 2;
    final icon = kind < _icons.length ? _icons[kind] : Icons.local_shipping;
    // A deeper shade of the theme's primary, for the no-photo gradient
    final primaryDeep = Color.lerp(colorScheme.primary, Colors.black, 0.35)!;

    Widget placeholder() => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colorScheme.primary, primaryDeep],
            ),
          ),
          alignment: const Alignment(0, -0.45),
          child: Icon(icon, size: 40, color: Colors.white.withValues(alpha: 0.3)),
        );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: primaryDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAmbulance ? colorScheme.error : colorScheme.borderColor,
          width: isAmbulance ? 1.5 : 1,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          service.image.isNotEmpty
              ? AppNetworkImage(
                  service.image,
                  width: double.infinity,
                  height: height,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => placeholder(),
                )
              : placeholder(),
          // Dark fade so the text stays readable on any photo
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.25, 0.6, 1],
                colors: [Colors.transparent, Color(0x99000000), Color(0xE6000000)],
              ),
            ),
          ),
          // Whole card opens the service; the call button below sits on top of this
          Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap),
          ),
          if (isAmbulance)
            Positioned(
              right: 6,
              top: 6,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: colorScheme.error,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    TKeys.vehiclesAvailable24.tr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onError,
                      fontWeight: FontWeight.w900,
                      fontSize: 9,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.localizedTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                      if (service.basePrice > 0) ...[
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(text: '${TKeys.vehiclesFrom.tr} '),
                            TextSpan(
                              text: formatTaka(service.basePrice),
                              style: const TextStyle(
                                color: VehicleStrip.yellow,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(color: Colors.white70),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (isAmbulance) ...[
                      // Icon-only call button: no room for a label here
                      Material(
                        color: colorScheme.error,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => launchSafeUrl('tel:${VehicleStrip.supportPhone}'),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.phone_in_talk,
                              size: 15,
                              color: colorScheme.onError,
                              semanticLabel: TKeys.vehiclesCall.tr,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: _Pill(
                        label: TKeys.vehiclesBook.tr,
                        icon: Icons.arrow_forward,
                        iconAfter: true,
                        // Light: white with green text; dark: dark with light-green text
                        background: colorScheme.surface,
                        foreground: colorScheme.primary,
                        onTap: onTap,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool iconAfter;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _Pill({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.iconAfter = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = Flexible(
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
    final glyph = Icon(icon, size: 13, color: foreground);

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: iconAfter
                ? [text, const SizedBox(width: 3), glyph]
                : [glyph, const SizedBox(width: 3), text],
          ),
        ),
      ),
    );
  }
}
