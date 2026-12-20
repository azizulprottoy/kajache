import '../../core/auth/auth_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/error/api_error.dart';
import '../../core/utils/app_services.dart';
import '../../core/utils/translation_keys.dart';
import '../verification/verification_models.dart';
import '../verification/verification_page.dart';
import '../verification/verification_repository.dart';

/// Why a technician can't see or bid on open jobs.
///
/// Web: NotApprovedNotice.jsx + the status badge in
/// TechnicianDashboardView.jsx. API: subscription.service.js
/// assertTechnicianCanBid (verification approved AND an active subscription).
enum TechnicianAccessBlock { none, pending, rejected, noSubscription }

/// Loads GET /subscriptions/my once and shares the result between the
/// technician home, the instant/recruitment pages and the bid flows.
class TechnicianAccessController extends GetxController {
  final VerificationRepository _repository = VerificationRepository();

  final Rxn<TechnicianSubscription> subscription = Rxn<TechnicianSubscription>();
  bool _loading = false;
  bool _attempted = false;

  @override
  void onInit() {
    super.onInit();
    // Permanent controller: forget the previous account's status on sign-out
    ever<bool>(AuthSession.signedIn, (signedIn) {
      if (!signedIn) {
        subscription.value = null;
        _attempted = false;
      }
    });
  }

  static TechnicianAccessController ensure() {
    if (Get.isRegistered<TechnicianAccessController>()) {
      return Get.find<TechnicianAccessController>();
    }
    return Get.put(TechnicianAccessController(), permanent: true);
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _attempted = true;
    try {
      subscription.value = await _repository.getMySubscription();
    } catch (_) {
      // Leave the last known status; the banner only shows on a known block.
    } finally {
      _loading = false;
    }
  }

  TechnicianAccessBlock get block {
    final sub = subscription.value;
    if (sub == null) return TechnicianAccessBlock.none;
    if (sub.verificationStatus == 'rejected') return TechnicianAccessBlock.rejected;
    if (!sub.isVerified) return TechnicianAccessBlock.pending;
    if (!sub.isActive) return TechnicianAccessBlock.noSubscription;
    return TechnicianAccessBlock.none;
  }

  /// Loads once on first use; pages refresh it explicitly afterwards.
  void loadOnce() {
    if (!_attempted) load();
  }
}

/// 403 from a bid/application/browse call because the technician isn't
/// verified or has no active subscription.
bool isTechnicianAccessError(Object error) {
  if (error is! DioException || error.response?.statusCode != 403) return false;
  final message = apiErrorMessage(error, fallback: '').toLowerCase();
  return message.contains('verified technician') ||
      message.contains('approved technician') ||
      message.contains('subscription');
}

/// Shows the right message for a failed bid. Verification/subscription
/// refusals get a dialog pointing at Verify & Plan; anything else falls back
/// to the normal error toast.
void showBidError(Object error) {
  if (!isTechnicianAccessError(error)) {
    AppServices.showApiError(error);
    return;
  }
  final access = TechnicianAccessController.ensure();
  access.load();
  Get.dialog(
    _BidBlockedDialog(serverMessage: apiErrorMessage(error, fallback: '')),
  );
}

void openVerifyAndPlan() {
  Get.to(() => const VerificationPage())?.then((_) {
    TechnicianAccessController.ensure().load();
  });
}

class _BidBlockedDialog extends StatelessWidget {
  final String serverMessage;

  const _BidBlockedDialog({required this.serverMessage});

  @override
  Widget build(BuildContext context) {
    final lower = serverMessage.toLowerCase();
    final isSubscription = lower.contains('subscription');
    return AlertDialog(
      icon: Icon(Icons.verified_user_outlined, color: Colors.amber.shade700),
      title: Text(TKeys.bidBlockedTitle.tr),
      content: Text(
        isSubscription ? TKeys.techNoPlanText.tr : TKeys.techPendingText.tr,
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: Text(TKeys.notNow.tr),
        ),
        FilledButton(
          onPressed: () {
            Get.back();
            openVerifyAndPlan();
          },
          child: Text(TKeys.openVerifyAndPlan.tr),
        ),
      ],
    );
  }
}

/// Amber notice for technicians who can't bid yet (web NotApprovedNotice).
/// Renders nothing once the technician is verified with an active plan.
class TechnicianAccessBanner extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const TechnicianAccessBanner({
    super.key,
    this.margin = const EdgeInsets.only(bottom: 16),
  });

  @override
  Widget build(BuildContext context) {
    final access = TechnicianAccessController.ensure();
    access.loadOnce();
    return Obx(() {
      final block = access.block;
      if (block == TechnicianAccessBlock.none) return const SizedBox.shrink();
      final (title, text) = switch (block) {
        TechnicianAccessBlock.rejected =>
          (TKeys.techRejectedTitle.tr, TKeys.techRejectedText.tr),
        TechnicianAccessBlock.noSubscription =>
          (TKeys.techNoPlanTitle.tr, TKeys.techNoPlanText.tr),
        _ => (TKeys.techPendingTitle.tr, TKeys.techPendingText.tr),
      };
      final isRejected = block == TechnicianAccessBlock.rejected;
      final accent = isRejected ? Colors.red : Colors.amber;
      return Container(
        width: double.infinity,
        margin: margin,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: accent.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shield_outlined, color: accent.shade700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: accent.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(text, style: TextStyle(fontSize: 13, color: accent.shade900)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: openVerifyAndPlan,
              style: FilledButton.styleFrom(backgroundColor: accent.shade700),
              icon: const Icon(Icons.verified_user_outlined, size: 18),
              label: Text(TKeys.openVerifyAndPlan.tr),
            ),
          ],
        ),
      );
    });
  }
}

/// Small "Verified Pro / Verification Pending / Rejected" chip, like the
/// web dashboard header (TechnicianDashboardView.jsx ~50-55, 109-114).
class TechnicianStatusBadge extends StatelessWidget {
  final Color? onColor;

  const TechnicianStatusBadge({super.key, this.onColor});

  @override
  Widget build(BuildContext context) {
    final access = TechnicianAccessController.ensure();
    access.loadOnce();
    return Obx(() {
      final sub = access.subscription.value;
      if (sub == null) return const SizedBox.shrink();
      final approved = sub.isVerified;
      final label = approved
          ? TKeys.verifiedPro.tr
          : sub.verificationStatus == 'rejected'
              ? TKeys.verificationRejectedBadge.tr
              : TKeys.verificationPendingBadge.tr;
      final color = onColor ?? Theme.of(context).colorScheme.onSurface;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            approved ? Icons.verified_rounded : Icons.shield_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      );
    });
  }
}
