import 'package:get/get.dart';

import '../../../core/error/api_error.dart';
import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import 'gateway_checkout_page.dart';
import 'gateway_models.dart';
import 'gateway_repository.dart';

/// Runs a full online payment, like the web's useGatewayCheckout +
/// PaymentResultView:
/// 1. POST /{gateway}/create-payment for the order ([refId]).
/// 2. Open the gateway's checkout page in a WebView until it redirects to
///    the payment result URL (or the user closes it).
/// 3. Confirm with GET /{gateway}/query-payment, polling while pending; the
///    server settles and applies the payment to the order itself.
///
/// Shows a dialog for every outcome except [GatewayPaymentStatus.success],
/// which callers report in their own words. Returns null if the checkout
/// could not be started (an error dialog was already shown).
class GatewayCheckout {
  GatewayCheckout._();

  /// Back-off between status checks while a payment is still pending.
  static const _pollDelays = [2, 3, 4, 5, 8];

  static Future<GatewayPaymentStatus?> pay({
    required PaymentGateway gateway,
    required GatewayPurpose purpose,
    required String refId,
    String? couponCode,
    bool showOutcome = true,
  }) async {
    final repository = GatewayRepository();

    final GatewayCheckoutSession session;
    AppServices.showLoading(message: TKeys.gatewayStarting.tr);
    try {
      session = await repository.createPayment(
        gateway: gateway,
        purpose: purpose,
        refId: refId,
        couponCode: couponCode,
      );
    } catch (e) {
      AppServices.hideLoading();
      AppServices.showError(
        apiErrorMessage(e, fallback: TKeys.gatewayStartFailed.tr),
      );
      return null;
    }
    AppServices.hideLoading();

    final result = await Get.to<Map<String, String>>(
      () => GatewayCheckoutPage(
        checkoutUrl: session.redirectUrl,
        title: '${gateway.title} · ৳${session.amount}',
      ),
    );

    final status = await _confirm(repository, session, result);
    if (showOutcome) GatewayCheckout.showOutcome(status, result?['message']);
    return status;
  }

  /// Asks the server for the real outcome. The result URL's `status` is only
  /// used if the server can't be reached.
  static Future<GatewayPaymentStatus> _confirm(
    GatewayRepository repository,
    GatewayCheckoutSession session,
    Map<String, String>? result,
  ) async {
    var status = _statusFromResultUrl(result?['status']);

    AppServices.showLoading(message: TKeys.gatewayConfirming.tr);
    try {
      for (var attempt = 0; ; attempt++) {
        try {
          final transaction = await repository.queryPayment(
            gateway: session.gateway,
            reference: session.reference,
          );
          status = transaction.viewStatus;
        } catch (_) {
          // Keep the last known status and try again.
        }
        // Closed before paying: the transaction stays "Initiated" until the
        // gateway expires it, so there is nothing to wait for.
        if (result == null && status == GatewayPaymentStatus.pending) {
          return GatewayPaymentStatus.cancelled;
        }
        if (status != GatewayPaymentStatus.pending ||
            attempt >= _pollDelays.length) {
          return status;
        }
        await Future.delayed(Duration(seconds: _pollDelays[attempt]));
      }
    } finally {
      AppServices.hideLoading();
    }
  }

  static GatewayPaymentStatus _statusFromResultUrl(String? value) {
    switch (value) {
      case 'success':
        return GatewayPaymentStatus.success;
      case 'attention':
        return GatewayPaymentStatus.attention;
      case 'cancelled':
        return GatewayPaymentStatus.cancelled;
      case 'failed':
        return GatewayPaymentStatus.failed;
      default:
        return GatewayPaymentStatus.pending;
    }
  }

  /// Dialog for a non-success outcome (success is left to the caller).
  static void showOutcome(GatewayPaymentStatus status, [String? message]) {
    final detail = (message ?? '').trim();
    switch (status) {
      case GatewayPaymentStatus.success:
        return;
      case GatewayPaymentStatus.pending:
        AppServices.showInfo(
          TKeys.gatewayPendingMsg.tr,
          title: TKeys.gatewayPendingTitle.tr,
        );
      case GatewayPaymentStatus.attention:
        AppServices.showWarning(
          TKeys.gatewayAttentionMsg.tr,
          title: TKeys.gatewayAttentionTitle.tr,
        );
      case GatewayPaymentStatus.cancelled:
        AppServices.showWarning(
          TKeys.gatewayCancelledMsg.tr,
          title: TKeys.gatewayCancelledTitle.tr,
        );
      case GatewayPaymentStatus.failed:
        AppServices.showError(
          detail.isNotEmpty ? detail : TKeys.gatewayFailedMsg.tr,
          title: TKeys.gatewayFailedTitle.tr,
        );
    }
  }
}
