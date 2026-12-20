import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/network_info.dart';
import '../../../core/utils/translation_keys.dart';
import '../models/register_request_model.dart';
import '../models/register_response_model.dart';
import '../utils/bd_phone.dart';

class AuthRepository {
  final Dio _dio;
  final NetworkInfo _networkInfo;

  AuthRepository({
    Dio? dio,
    NetworkInfo? networkInfo,
  })  : _dio = dio ?? ApiClient.instance,
        _networkInfo = networkInfo ?? NetworkInfo();

  Future<RegisterResponseModel> register(
      RegisterRequestModel request,
      ) async {
    final isConnected = await _networkInfo.isConnected;

    if (!isConnected) {
      throw Exception(TKeys.noInternetConnection.tr);
    }

    final response = await _dio.post(
      ApiEndpoints.register,
      data: request.toJson(),
    );

    return RegisterResponseModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<LoginResponseModel> login(LoginRequestModel request) async {
    final isConnected = await _networkInfo.isConnected;

    if (!isConnected) {
      throw Exception(TKeys.noInternetConnection.tr);
    }

    final response = await _dio.post(
      ApiEndpoints.login,
      data: request.toJson(),
    );

    return LoginResponseModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  /// Whether Google sign-in is enabled on the server, and the Google OAuth
  /// web client ID the server verifies ID tokens against.
  Future<({bool enabled, String clientId})> getGoogleConfig() async {
    await _ensureConnected();
    final response = await _dio.get(ApiEndpoints.googleAuthConfig);
    final data = (response.data is Map ? response.data['data'] : null) as Map?;
    return (
      enabled: data?['enabled'] == true,
      clientId: (data?['clientId'] ?? '').toString(),
    );
  }

  /// Exchanges a Google ID token for an app session. [roleTitle] is only used
  /// when the server creates a new account ('customer' or 'technician').
  Future<LoginResponseModel> googleLogin({
    required String idToken,
    required String roleTitle,
  }) async {
    await _ensureConnected();
    final response = await _dio.post(
      ApiEndpoints.googleAuth,
      data: {'idToken': idToken, 'roleTitle': roleTitle},
    );
    return LoginResponseModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  /// Body for the reset endpoints: `{phone}` for a Bangladesh mobile number
  /// (normalized to 01XXXXXXXXX), otherwise `{email}`. The API accepts
  /// email, phone, phoneNumber or identifier and resolves either kind.
  static Map<String, dynamic> resetIdentifierBody(String identifier) {
    final phone = BdPhone.normalize(identifier);
    if (phone != null) return {'phone': phone};
    return {'email': identifier.trim().toLowerCase()};
  }

  // The API answers the same for unknown accounts, so this only fails on
  // network/validation/rate-limit errors (thrown as DioException).
  Future<void> forgotPassword(String identifier) async {
    await _ensureConnected();
    await _dio.post(
      ApiEndpoints.forgotPassword,
      data: resetIdentifierBody(identifier),
    );
  }

  Future<void> verifyResetCode(String identifier, String code) async {
    await _ensureConnected();
    await _dio.post(
      ApiEndpoints.verifyResetCode,
      data: {...resetIdentifierBody(identifier), 'code': code},
    );
  }

  Future<void> resetPassword(
    String identifier,
    String code,
    String newPassword,
  ) async {
    await _ensureConnected();
    await _dio.post(
      ApiEndpoints.resetPassword,
      data: {
        ...resetIdentifierBody(identifier),
        'code': code,
        'newPassword': newPassword,
      },
    );
  }

  /// How the server delivers reset codes: 'sms', 'email', 'both' or 'auto'
  /// (auto = by SMS for a phone number, by email for an email). Falls back
  /// to 'auto' when the setting can't be loaded, like the web.
  Future<String> getResetOtpChannel() async {
    try {
      final response = await _dio.get(ApiEndpoints.integrationsPublic);
      final data = response.data is Map ? response.data['data'] : null;
      final channel = data is Map && data['passwordReset'] is Map
          ? data['passwordReset']['otpChannel']?.toString()
          : null;
      const known = ['sms', 'email', 'both', 'auto'];
      return known.contains(channel) ? channel! : 'auto';
    } catch (_) {
      return 'auto';
    }
  }

  Future<void> _ensureConnected() async {
    if (!await _networkInfo.isConnected) {
      throw Exception(TKeys.noInternetConnection.tr);
    }
  }
}