import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kaj_ache/app/routes/app_routes.dart';

import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/booking_status_helper.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/shimmers/my_bookings_shimmer.dart';
import '../controller/my_booking_controller.dart';

class MyBookingPage extends GetView<MyBookingController> {
  const MyBookingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: CommonAppBar(
        title: TKeys.myBookings.tr,
        showBack: false,
        showLanguageToggle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const MyBookingsShimmer();
        }

        final items = controller.filteredBookings;
        final tabs = _FilterTabs(controller: controller);

        if (items.isEmpty) {
          final body = RefreshIndicator(
            onRefresh: controller.fetchBookings,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.sizeOf(context).height * 0.3),
                Icon(
                  Icons.calendar_month_outlined,
                  size: 64,
                  color: colorScheme.outline,
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    controller.bookings.isEmpty
                        ? TKeys.noBookingsFound.tr
                        : TKeys.noBookingsInTab.tr,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
          if (controller.bookings.isEmpty) return body;
          return Column(children: [tabs, Expanded(child: body)]);
        }

        final list = RefreshIndicator(
          onRefresh: controller.fetchBookings,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final booking = items[index];
              final statusInfo =
              BookingStatusHelper.of(booking.status);

              return Material(
                color: colorScheme.surface,
                elevation: 2,
                shadowColor: colorScheme.shadow.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Get.toNamed(
                      AppRoutes.myBookingDetails,
                      arguments: booking.id,
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.65,
                        ),
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top coloured accent
                        Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: statusInfo.color,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.handyman_outlined,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          booking.serviceName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          TKeys.bookingNumberLabel.trParams(
                                              {'id': _shortId(booking.id)}),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color:
                                            colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 120),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusInfo.color.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      child: Text(
                                        statusInfo.label,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: statusInfo.color,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              if (booking.details.trim().isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text(
                                  booking.details,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    height: 1.45,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],

                              const SizedBox(height: 16),
                              Divider(
                                height: 1,
                                color: colorScheme.outlineVariant,
                              ),
                              const SizedBox(height: 14),

                              _InformationRow(
                                icon: Icons.location_on_outlined,
                                text: _locationText(
                                  booking.address,
                                  booking.city,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _InformationRow(
                                icon: Icons.calendar_today_outlined,
                                text: '${booking.date} • ${booking.time}',
                              ),

                              const SizedBox(height: 16),

                              Row(
                                children: [
                                  Expanded(
                                    child: _SummaryItem(
                                      label: TKeys.minimumBudget.tr,
                                      value: '৳${booking.minLimit}',
                                      icon: Icons.payments_outlined,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 38,
                                    color: colorScheme.outlineVariant,
                                  ),
                                  Expanded(
                                    child: _SummaryItem(
                                      label: TKeys.totalBids.tr,
                                      value: '${booking.bidsCount}',
                                      icon: Icons.people_alt_outlined,
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                                ],
                              ),

                              if (booking.isDraft) ...[
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () async {
                                      await Get.toNamed(
                                        AppRoutes.myBookingDetails,
                                        arguments: {
                                          'bookingId': booking.id,
                                          'openSystemFee': true,
                                        },
                                      );
                                      controller.fetchBookings();
                                    },
                                    icon: const Icon(Icons.publish_outlined),
                                    label: Text(
                                      '${TKeys.placeOnline.tr} (৳${booking.systemFee})',
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
        return Column(children: [tabs, Expanded(child: list)]);
      }),
    );
  }

  static String _shortId(String id) {
    if (id.length <= 8) return id.toUpperCase();
    return id.substring(id.length - 8).toUpperCase();
  }

  static String _locationText(String address, String city) {
    return [address, city]
        .where((value) => value.trim().isNotEmpty)
        .join(', ');
  }
}

class _InformationRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InformationRow({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 17,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text.isEmpty ? TKeys.notSpecified.tr : text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// All / Active / Drafts / Done chips with counts, like the web dashboard.
class _FilterTabs extends StatelessWidget {
  final MyBookingController controller;

  const _FilterTabs({required this.controller});

  @override
  Widget build(BuildContext context) {
    final selected = controller.filterTab.value;
    final tabs = <(String, String)>[
      ('all', TKeys.bookingsTabAll.trParams({'count': '${controller.bookings.length}'})),
      ('active', TKeys.bookingsTabActive.trParams({'count': '${controller.activeCount}'})),
      if (controller.draftCount > 0)
        ('draft', TKeys.bookingsTabDrafts.trParams({'count': '${controller.draftCount}'})),
      ('completed', TKeys.bookingsTabDone.trParams({'count': '${controller.completedCount}'})),
    ];

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final (key, label) = tabs[index];
          return ChoiceChip(
            label: Text(label),
            selected: selected == key,
            onSelected: (_) => controller.setFilter(key),
          );
        },
      ),
    );
  }
}
