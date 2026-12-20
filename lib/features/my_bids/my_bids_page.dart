import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/context_extension.dart';
import '../../core/error/api_error.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/network_info.dart';
import '../../core/utils/translation_keys.dart';
import '../../shared/widgets/common_app_bar.dart';
import '../home/models/available_booking_response_model.dart';
import '../sbooking/booking_details_arguments.dart';

/// Every bid the technician has placed, newest first, any status.
///
/// Web: TechnicianDashboardView.jsx "My Placed Bids" tab (~410-495), backed
/// by GET /booking/provider/bids.
class MyBidsController extends GetxController {
  final Dio _dio = ApiClient.instance;
  final NetworkInfo _networkInfo = NetworkInfo();

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<ProviderBidModel> bids = <ProviderBidModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchBids();
  }

  Future<void> fetchBids() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      if (!await _networkInfo.isConnected) {
        throw Exception('No internet connection.');
      }
      final response = await _dio.get(ApiEndpoints.providerBids);
      final payload = Map<String, dynamic>.from(response.data);
      final data = payload['data'] is List ? payload['data'] as List : const [];
      final list = data
          .whereType<Map>()
          .map((e) => ProviderBidModel.fromJson(Map<String, dynamic>.from(e)))
          .where((b) => b.bookingId.isNotEmpty)
          .toList()
        ..sort((a, b) {
          final ad = a.createdAt, bd = b.createdAt;
          if (ad == null || bd == null) return 0;
          return bd.compareTo(ad);
        });
      bids.assignAll(list);
    } catch (e) {
      errorMessage.value = apiErrorMessage(e);
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }
}

class MyBidsPage extends StatelessWidget {
  const MyBidsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(MyBidsController());
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: const CommonAppBar(
        title: 'my_bids',
        showBack: true,
        showLanguageToggle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.bids.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: controller.fetchBids,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text(
                TKeys.myBidsTitle.tr,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                TKeys.myBidsSubtitle.tr,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              if (controller.errorMessage.value.isNotEmpty &&
                  controller.bids.isEmpty)
                _Message(
                  icon: Icons.error_outline,
                  title: controller.errorMessage.value,
                  action: FilledButton(
                    onPressed: controller.fetchBids,
                    child: Text(TKeys.retry.tr),
                  ),
                )
              else if (controller.bids.isEmpty)
                _Message(
                  icon: Icons.send_outlined,
                  title: TKeys.noBidsSubmitted.tr,
                  text: TKeys.noBidsSubmittedText.tr,
                )
              else
                for (final bid in controller.bids)
                  _BidTile(
                    bid: bid,
                    onTap: () async {
                      await Get.toNamed(
                        AppRoutes.bookingDetails,
                        arguments:
                            BookingDetailsArgument(bookingId: bid.bookingId),
                      );
                      controller.fetchBids();
                    },
                  ),
            ],
          ),
        );
      }),
    );
  }
}

/// Status chip label + colour for a bid.
(String, Color) bidStatusStyle(ProviderBidModel bid) {
  if (bid.isSelected) return (TKeys.bidStatusSelected.tr, Colors.green);
  switch (bid.status.trim().toLowerCase()) {
    case 'active':
      return (TKeys.bidStatusActive.tr, Colors.blue);
    case 'rejected':
      return (TKeys.bidStatusRejected.tr, Colors.red);
    case 'cancelled':
      return (TKeys.bidStatusCancelled.tr, Colors.grey);
    case 'pending_reassignment':
      return (TKeys.bidStatusReassignment.tr, Colors.orange);
    case 'schedule_conflict':
      return (TKeys.bidStatusScheduleConflict.tr, Colors.orange);
    default:
      return (
        bid.status.isEmpty ? TKeys.pending.tr : bid.status.replaceAll('_', ' '),
        Colors.blueGrey,
      );
  }
}

class _BidTile extends StatelessWidget {
  final ProviderBidModel bid;
  final VoidCallback onTap;

  const _BidTile({required this.bid, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, color) = bidStatusStyle(bid);
    final title = bid.bookingTitle.trim().isNotEmpty
        ? bid.bookingTitle.trim()
        : (bid.serviceTitle.trim().isNotEmpty
            ? bid.serviceTitle
            : TKeys.customerRequestFallback.tr);
    final schedule = [bid.scheduleDate, bid.scheduleTime]
        .where((v) => v.trim().isNotEmpty)
        .join(' • ');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bid.isSelected ? Colors.green.shade50 : colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: bid.isSelected ? Colors.green.shade300 : colors.borderColor,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (bid.price != null)
                  Text(
                    TKeys.bidAmountLabel.trParams({'price': '${bid.price}'}),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (bid.bookingStatus.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                TKeys.jobStatusLabel.trParams(
                    {'status': bid.bookingStatus.replaceAll('_', ' ')}),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 6),
            _Line(
              icon: Icons.location_on_outlined,
              text: bid.address.isNotEmpty
                  ? bid.address
                  : TKeys.addressNotSpecified.tr,
            ),
            if (schedule.isNotEmpty)
              _Line(icon: Icons.calendar_today_outlined, text: schedule),
            _Line(
              icon: Icons.schedule_outlined,
              text: TKeys.estArrivalLabel.trParams({
                'eta': bid.estimatedArrival.isNotEmpty
                    ? bid.estimatedArrival
                    : TKeys.defaultEta.tr,
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Line({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? text;
  final Widget? action;

  const _Message({
    required this.icon,
    required this.title,
    this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          Icon(icon, size: 48, color: colors.outline),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style:
                theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(
              text!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}
