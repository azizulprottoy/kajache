import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/network_info.dart';
import 'verification_models.dart';

class VerificationRepository {
  final Dio _dio;
  final NetworkInfo _networkInfo;

  VerificationRepository({Dio? dio, NetworkInfo? networkInfo})
    : _dio = dio ?? ApiClient.instance,
      _networkInfo = networkInfo ?? NetworkInfo();

  Future<void> _requireConnection() async {
    if (!await _networkInfo.isConnected) {
      throw Exception('No internet connection.');
    }
  }

  Future<List<VerificationRequirement>> getRequirements() async {
    await _requireConnection();
    final res = await _dio.get(ApiEndpoints.verificationRequirements);
    final data = res.data is Map ? res.data['data'] : null;
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map(
          (e) => VerificationRequirement.fromJson(Map<String, dynamic>.from(e)),
        )
        .where((r) => r.code.isNotEmpty)
        .toList();
  }

  Future<TechnicianSubscription> getMySubscription() async {
    await _requireConnection();
    final res = await _dio.get(ApiEndpoints.mySubscription);
    final data = res.data is Map ? res.data['data'] : null;
    return TechnicianSubscription.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
    );
  }

  /// Free plans use paymentMethod 'free'; manual transfers need a
  /// transaction ID. Gateway payments are applied by the server itself.
  Future<void> subscribe({
    required String planId,
    required String paymentMethod,
    String transactionId = '',
  }) async {
    await _requireConnection();
    await _dio.post(
      ApiEndpoints.subscribe,
      data: {
        'planId': planId,
        'paymentMethod': paymentMethod,
        if (transactionId.isNotEmpty) 'transactionId': transactionId,
      },
    );
  }

  /// Multipart fields match the web: file (front/main) and backFile.
  Future<void> uploadDocument({
    required VerificationRequirement requirement,
    required File front,
    File? back,
    String documentNumber = '',
  }) async {
    await _requireConnection();
    final form = FormData.fromMap({
      'documentCode': requirement.code,
      'documentName': requirement.name,
      if (documentNumber.trim().isNotEmpty)
        'documentNumber': documentNumber.trim(),
      'file': await MultipartFile.fromFile(
        front.path,
        filename: front.path.split('/').last,
      ),
      if (back != null)
        'backFile': await MultipartFile.fromFile(
          back.path,
          filename: back.path.split('/').last,
        ),
    });
    await _dio.post(
      ApiEndpoints.verificationUpload,
      data: form,
      options: Options(contentType: 'multipart/form-data'),
    );
  }
}
