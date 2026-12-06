import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/network_info.dart';
import 'gateway_models.dart';

class GatewayRepository {
  final Dio _dio;
  final NetworkInfo _networkInfo;

  GatewayRepository({Dio? dio, NetworkInfo? networkInfo})
      : _dio = dio ?? ApiClient.instance,
        _networkInfo = networkInfo ?? NetworkInfo();

  Future<void> _ensureConnected() async {
    if (!await _networkInfo.isConnected) {
      throw Exception('No internet connection.');
    }
  }

  /// Gateways that are active and configured on the server, EPS first.
  /// Any error means "none available", like the web app.
  Future<List<PaymentGateway>> availableGateways() async {
    try {
      await _ensureConnected();
      final response = await _dio.get(ApiEndpoints.gatewayAvailability);
      final data = (response.data is Map ? response.data['data'] : null) as Map?;
      return [
        if (data?['eps'] == true) PaymentGateway.eps,
        if (data?['bkash'] == true) PaymentGateway.bkash,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Starts a checkout. The server computes the amount from the order
  /// ([refId]); [couponCode] is only accepted for booking_fee.
  Future<GatewayCheckoutSession> createPayment({
    required PaymentGateway gateway,
    required GatewayPurpose purpose,
    required String refId,
    String? couponCode,
  }) async {
    await _ensureConnected();
    final response = await _dio.post(
      ApiEndpoints.gatewayCreatePayment(gateway.apiName),
      data: {
        'purpose': purpose.apiName,
        'refId': refId,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim(),
      },
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    final session = GatewayCheckoutSession.fromJson(gateway, data);
    if (session.redirectUrl.isEmpty || session.reference.isEmpty) {
      throw Exception('The payment gateway did not return a checkout page.');
    }
    return session;
  }

  /// Re-checks the payment with the gateway. The server also applies a late
  /// payment to the order here, so polling this can complete it.
  Future<GatewayTransaction> queryPayment({
    required PaymentGateway gateway,
    required String reference,
  }) async {
    await _ensureConnected();
    final response = await _dio.get(
      ApiEndpoints.gatewayQueryPayment(gateway.apiName),
      queryParameters: {
        gateway == PaymentGateway.eps ? 'merchantTransactionId' : 'paymentID':
            reference,
      },
    );
    return GatewayTransaction.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }
}
