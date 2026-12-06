import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/utils/money_format.dart';
import '../../../../core/utils/safe_links.dart';
import '../../../../core/utils/translation_keys.dart';
import '../../../../shared/widgets/app_network_image.dart';
import '../../controllers/home_controller.dart';
import '../../models/services_response_model.dart';

/// Vehicle rental strip (van, truck, ambulance), matching the website's
/// home section: photo cards with the title, a one-line description, price
/// and actions over a dark fade. Renders nothing when there are no vehicle
/// services.
class VehicleStrip extends StatelessWidget {
  final List<ServiceModel> services;
  final ValueChanged<ServiceModel> onServiceTap;

  const VehicleStrip({
    super.key,
    required this.services,
    required this.onServiceTap,
  });

  // Brand colours used by the website section
  static const green = Color(0xFF0B4C24);
  static const yellow = Color(0xFFFBC40F);
  // Same support number as the website footer
  static const supportPhone = '+8801309403219';

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final cardWidth = (MediaQuery.of(context).size.width * 0.74).clamp(230.0, 300.0);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.fromLTRB(16, 18, 0, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TKeys.vehiclesTitle.tr,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.w900,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  TKeys.vehiclesSubtitle.tr,
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 272,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: services.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _VehicleCard(
                service: services[i],
                width: cardWidth,
                onTap: () => onServiceTap(services[i]),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.emergency_outlined, size: 15, color: Colors.red.shade500),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    TKeys.vehiclesEmergencyNote.tr,
                    style: theme.textTheme.labelSmall?.copyWith(color: Colors.black54),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final ServiceModel service;
  final double width;
  final VoidCallback onTap;

  const _VehicleCard({required this.service, required this.width, required this.onTap});

  static const _icons = [Icons.pedal_bike, Icons.local_shipping, Icons.emergency];
  static const _blurbs = [TKeys.vehiclesKindVan, TKeys.vehiclesKindTruck, TKeys.vehiclesKindAmbulance];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kind = HomeController.vehicleKindIndex(service);
    final isAmbulance = kind == 2;
    final icon = kind < _icons.length ? _icons[kind] : Icons.local_shipping;
    final blurb = kind < _blurbs.length ? _blurbs[kind].tr : '';

    Widget placeholder() => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF15803D), VehicleStrip.green],
            ),
          ),
          alignment: const Alignment(0, -0.45),
          child: Icon(icon, size: 72, color: Colors.white.withValues(alpha: 0.3)),
        );

    return Container(
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF08381A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isAmbulance ? Colors.red.shade400 : Colors.black12,
          width: isAmbulance ? 1.5 : 1,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          service.image.isNotEmpty
              ? AppNetworkImage(
                  service.image,
                  width: width,
                  height: 272,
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
              right: 12,
              top: 12,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    TKeys.vehiclesAvailable24.tr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.localizedTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (blurb.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          blurb,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (service.basePrice > 0)
                      Flexible(
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                            ),
                            child: Text.rich(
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
                              style: theme.textTheme.labelMedium?.copyWith(color: Colors.white70),
                            ),
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (isAmbulance) ...[
                      _Pill(
                        label: TKeys.vehiclesCall.tr,
                        icon: Icons.phone_in_talk,
                        background: Colors.red.shade600,
                        foreground: Colors.white,
                        onTap: () => launchSafeUrl('tel:${VehicleStrip.supportPhone}'),
                      ),
                      const SizedBox(width: 6),
                    ],
                    _Pill(
                      label: TKeys.vehiclesBook.tr,
                      icon: Icons.arrow_forward,
                      iconAfter: true,
                      background: Colors.white,
                      foreground: VehicleStrip.green,
                      onTap: onTap,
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
    final text = Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: foreground,
            fontWeight: FontWeight.bold,
          ),
    );
    final glyph = Icon(icon, size: 15, color: foreground);

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: iconAfter
                ? [text, const SizedBox(width: 4), glyph]
                : [glyph, const SizedBox(width: 4), text],
          ),
        ),
      ),
    );
  }
}
