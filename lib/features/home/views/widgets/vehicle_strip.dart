import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/utils/money_format.dart';
import '../../../../core/utils/safe_links.dart';
import '../../../../core/utils/translation_keys.dart';
import '../../../../shared/widgets/app_network_image.dart';
import '../../controllers/home_controller.dart';
import '../../models/services_response_model.dart';

/// Vehicle rental strip (van, truck, ambulance), matching the website's
/// home section. Renders nothing when there are no vehicle services.
class VehicleStrip extends StatelessWidget {
  final List<ServiceModel> services;
  final ValueChanged<ServiceModel> onServiceTap;

  const VehicleStrip({
    super.key,
    required this.services,
    required this.onServiceTap,
  });

  // Brand colours used by the website section
  static const _green = Color(0xFF0B4C24);
  static const _yellow = Color(0xFFFBC40F);
  // Same support number as the website footer
  static const _supportPhone = '+8801309403219';

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.fromLTRB(14, 16, 0, 14),
      decoration: BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _yellow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    TKeys.vehiclesBadge.tr.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: _green,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  TKeys.vehiclesTitle.tr,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  TKeys.vehiclesSubtitle.tr,
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 232,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 14),
              itemCount: services.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _VehicleCard(
                service: services[i],
                onTap: () => onServiceTap(services[i]),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Text(
              TKeys.vehiclesEmergencyNote.tr,
              style: theme.textTheme.labelSmall?.copyWith(color: Colors.white60),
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

  static const _icons = [Icons.pedal_bike, Icons.local_shipping, Icons.emergency];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kind = HomeController.vehicleKindIndex(service);
    final isAmbulance = kind == 2;
    final icon = kind < _icons.length ? _icons[kind] : Icons.local_shipping;
    final accent = isAmbulance ? Colors.red.shade600 : VehicleStrip._yellow;
    final onAccent = isAmbulance ? Colors.white : VehicleStrip._green;

    Widget placeholder() => Container(
          color: const Color(0xFFE8F5E9),
          alignment: Alignment.center,
          child: Icon(icon, size: 40, color: Colors.green.shade700),
        );

    return Container(
      width: 200,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isAmbulance ? Border.all(color: Colors.red.shade400, width: 1.5) : null,
      ),
      child: Column(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 110,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        service.image.isNotEmpty
                            ? AppNetworkImage(
                                service.image,
                                width: 200,
                                height: 110,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => placeholder(),
                              )
                            : placeholder(),
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, size: 18, color: onAccent),
                          ),
                        ),
                        if (isAmbulance)
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                    child: Text(
                      service.localizedTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.black87,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Row(
                      children: [
                        if (service.basePrice > 0)
                          Expanded(
                            child: Text.rich(
                              TextSpan(children: [
                                TextSpan(text: '${TKeys.vehiclesFrom.tr} '),
                                TextSpan(
                                  text: formatTaka(service.basePrice),
                                  style: TextStyle(
                                    color: Colors.green.shade700,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
                            ),
                          )
                        else
                          const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: VehicleStrip._green,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            TKeys.vehiclesBook.tr,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isAmbulance)
            Material(
              color: Colors.red.shade600,
              child: InkWell(
                onTap: () => launchSafeUrl('tel:${VehicleStrip._supportPhone}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.phone_in_talk, size: 16, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        TKeys.vehiclesCallNow.tr,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
