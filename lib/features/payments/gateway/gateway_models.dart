/// Online payment gateways the backend supports (redirect checkout).
enum PaymentGateway {
  eps('eps', 'EPS', 'Cards / MFS / Internet Banking'),
  bkash('bkash', 'bKash', 'bKash account');

  const PaymentGateway(this.apiName, this.title, this.subtitle);

  /// Path segment used by the API: /eps/..., /bkash/...
  final String apiName;
  final String title;
  final String subtitle;

  /// Method id used in payment pickers, matching the web app's option ids.
  String get optionId => 'gateway_$apiName';

  static PaymentGateway? fromOptionId(String? id) {
    for (final gateway in values) {
      if (gateway.optionId == id) return gateway;
    }
    return null;
  }
}

/// What a gateway payment is for. Values are the server's `purpose` strings.
enum GatewayPurpose {
  systemFee('system_fee'),
  bookingFee('booking_fee'),
  instantServiceFee('instant_service_fee'),
  recruitmentFee('recruitment_fee'),
  subscriptionFee('subscription_fee');

  const GatewayPurpose(this.apiName);
  final String apiName;
}

/// Final state of a gateway payment, as the web's PaymentResultView shows it.
enum GatewayPaymentStatus {
  /// Paid and applied to the order.
  success,

  /// Not settled yet (gateway still processing, or the order not updated).
  pending,

  /// Paid, but the server couldn't apply it to the order; needs support.
  attention,
  cancelled,
  failed,
}

/// Response of POST /{gateway}/create-payment.
class GatewayCheckoutSession {
  final PaymentGateway gateway;

  /// EPS merchantTransactionId or bKash paymentID; used to query the result.
  final String reference;
  final String redirectUrl;
  final num amount;

  const GatewayCheckoutSession({
    required this.gateway,
    required this.reference,
    required this.redirectUrl,
    required this.amount,
  });

  factory GatewayCheckoutSession.fromJson(
    PaymentGateway gateway,
    Map<String, dynamic> data,
  ) {
    final reference = gateway == PaymentGateway.eps
        ? data['merchantTransactionId']
        : data['paymentID'];
    return GatewayCheckoutSession(
      gateway: gateway,
      reference: (reference ?? '').toString(),
      redirectUrl:
          (data['redirectUrl'] ?? data['bkashURL'] ?? '').toString(),
      amount: num.tryParse('${data['amount']}') ?? 0,
    );
  }
}

/// Response of GET /{gateway}/query-payment, reduced to what the app needs.
class GatewayTransaction {
  final String status;
  final String purpose;
  final bool fulfilled;
  final String fulfillmentError;
  final String failureReason;

  const GatewayTransaction({
    required this.status,
    required this.purpose,
    required this.fulfilled,
    required this.fulfillmentError,
    required this.failureReason,
  });

  factory GatewayTransaction.fromJson(Map<String, dynamic> data) {
    return GatewayTransaction(
      status: (data['status'] ?? data['transactionStatus'] ?? '').toString(),
      purpose: (data['purpose'] ?? '').toString(),
      fulfilled: data['fulfilled'] == true,
      fulfillmentError: (data['fulfillmentError'] ?? '').toString(),
      failureReason: (data['failureReason'] ?? '').toString(),
    );
  }

  /// Same mapping as the web's `viewFromTransaction`.
  GatewayPaymentStatus get viewStatus {
    switch (status) {
      case 'Completed':
      case 'Refunded':
        if (fulfillmentError.isNotEmpty) return GatewayPaymentStatus.attention;
        if (!fulfilled && purpose != 'admin_test') {
          return GatewayPaymentStatus.pending;
        }
        return GatewayPaymentStatus.success;
      case 'Cancelled':
        return GatewayPaymentStatus.cancelled;
      case 'Failed':
        return GatewayPaymentStatus.failed;
      default:
        return GatewayPaymentStatus.pending;
    }
  }
}
