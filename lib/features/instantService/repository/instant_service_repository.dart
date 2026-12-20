// =============================
// INSTANT SERVICE REPOSITORY
// =============================
//
// Backend: /api/v1/instantService. Fee is paid AFTER a bid is selected
// (status `bid_selected`), unlike the old booking flow where payment was
// upfront. Mirrors `lib/features/booking/repository/booking_repository.dart`
// + `lib/features/my_bookings/repository/my_booking_repository.dart` +
// `lib/features/sbooking/booking_details_repository.dart` conventions.

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/network_info.dart';
import '../model/instant_service_model.dart';

class InstantServiceRepository {
  final Dio _dio;
  final NetworkInfo _networkInfo;

  InstantServiceRepository({Dio? dio, NetworkInfo? networkInfo})
      : _dio = dio ?? ApiClient.instance,
        _networkInfo = networkInfo ?? NetworkInfo();

  Future<void> _requireConnection() async {
    if (!await _networkInfo.isConnected) {
      throw Exception('No internet connection');
    }
  }

  /// Creates an instant service. `client` is set server-side from the JWT —
  /// do not send it. Status starts as `bidding_open` immediately (no fee due
  /// yet).
  Future<InstantServiceModel> createInstantService({
    required String title,
    String? image,
    required String details,
    String? category,
    required int priceMin,
    required int priceMax,
    required InstantServiceLocationModel location,
    InstantServiceScheduleModel? schedule,
    File? imageFile,
  }) async {
    await _requireConnection();

    final response = await _dio.post(
      ApiEndpoints.instantService,
      data: imageFile != null
          ? await _instantServiceFormData(
              title: title,
              details: details,
              category: category,
              priceMin: priceMin,
              priceMax: priceMax,
              location: location,
              schedule: schedule,
              imageFile: imageFile,
            )
          : {
              "title": title,
              if (image != null && image.trim().isNotEmpty) "image": image,
              "details": details,
              if (category != null && category.trim().isNotEmpty)
                "category": category,
              "priceMin": priceMin,
              "priceMax": priceMax,
              "location": location.toJson(),
              if (schedule != null && !schedule.isEmpty)
                "schedule": schedule.toJson(),
            },
      options: imageFile != null
          ? Options(contentType: 'multipart/form-data')
          : null,
    );

    final payload = Map<String, dynamic>.from(response.data);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'Failed to create instant service');
    }

    return InstantServiceModel.fromJson(
      Map<String, dynamic>.from(payload['data']),
    );
  }

  /// Builds a multipart body for `createInstantService` when a cover image
  /// is attached. `location`/`schedule` must be sent as JSON-encoded strings
  /// since multipart form fields don't survive as nested objects — the
  /// backend route does `JSON.parse()` on them when they arrive as strings.
  Future<FormData> _instantServiceFormData({
    required String title,
    required String details,
    String? category,
    required int priceMin,
    required int priceMax,
    required InstantServiceLocationModel location,
    InstantServiceScheduleModel? schedule,
    required File imageFile,
  }) async {
    final fields = <String, dynamic>{
      'title': title,
      'details': details,
      if (category != null && category.trim().isNotEmpty) 'category': category,
      'priceMin': priceMin,
      'priceMax': priceMax,
      'location': jsonEncode(location.toJson()),
      if (schedule != null && !schedule.isEmpty)
        'schedule': jsonEncode(schedule.toJson()),
      'image': await MultipartFile.fromFile(
        imageFile.path,
        filename: imageFile.path.split(Platform.pathSeparator).last,
      ),
    };

    return FormData.fromMap(fields);
  }

  Future<List<InstantServiceModel>> getMyInstantServices() async =>
      (await getMyInstantServicesPage()).items;

  /// One page of the customer's own instant services. The API pages this
  /// list (default 50) and returns `total` alongside `data`.
  Future<({List<InstantServiceModel> items, int total})>
      getMyInstantServicesPage({int page = 1, int limit = 50}) async {
    await _requireConnection();

    final response = await _dio.get(
      ApiEndpoints.myInstantServices,
      queryParameters: {'page': page, 'limit': limit},
    );
    final payload = Map<String, dynamic>.from(response.data);

    final List list = payload['data'] ?? [];
    final items = list
        .whereType<Map>()
        .map((e) => InstantServiceModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final total = int.tryParse(payload['total']?.toString() ?? '') ??
        ((page - 1) * limit + items.length);
    return (items: items, total: total);
  }

  Future<List<InstantServiceModel>> getAvailableInstantServices() async {
    await _requireConnection();

    final response = await _dio.get(ApiEndpoints.availableInstantServices);
    final payload = Map<String, dynamic>.from(response.data);

    final List list = payload['data'] ?? [];
    return list
        .map((e) => InstantServiceModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Technician: instant jobs where the customer picked this technician's bid,
  /// including finished and cancelled ones (history). `/available` only lists
  /// open jobs, so these would otherwise be unreachable after selection.
  /// A selected bid becomes `cancelled` when the customer cancels the job.
  Future<List<InstantServiceModel>> getMyInstantJobs() async {
    await _requireConnection();

    final response = await _dio.get(ApiEndpoints.instantProviderBids);
    final payload = Map<String, dynamic>.from(response.data);

    final List list = payload['data'] ?? [];
    return list
        .whereType<Map>()
        .map((raw) => Map<String, dynamic>.from(raw))
        .where((bid) =>
            (bid['status']?.toString() == 'selected' ||
                bid['status']?.toString() == 'cancelled') &&
            bid['instantService'] is Map)
        .map((bid) => InstantServiceModel.fromJson({
              ...Map<String, dynamic>.from(bid['instantService']),
              'hasBid': true,
              'myBid': {
                '_id': bid['_id'],
                'status': bid['status'],
                'price': bid['price'],
                'message': bid['message'],
                'estimatedArrival': bid['estimatedArrival'],
              },
            }))
        .where((job) => job.status != 'bidding_open')
        .toList();
  }

  Future<InstantServiceDetailsModel> getInstantService(String id) async {
    await _requireConnection();

    final response = await _dio.get(ApiEndpoints.instantServiceById(id));
    final payload = Map<String, dynamic>.from(response.data);

    if (payload['data'] is! Map) {
      throw Exception('Invalid instant service response');
    }

    return InstantServiceDetailsModel.fromJson(
      Map<String, dynamic>.from(payload['data']),
    );
  }

  Future<InstantServiceBidModel> placeBid({
    required String instantServiceId,
    required int price,
    String? message,
    String? estimatedArrival,
  }) async {
    await _requireConnection();

    final response = await _dio.post(
      ApiEndpoints.instantServiceBid_(instantServiceId),
      data: {
        "price": price,
        if (message != null && message.trim().isNotEmpty) "message": message,
        if (estimatedArrival != null && estimatedArrival.trim().isNotEmpty)
          "estimatedArrival": estimatedArrival,
      },
    );

    final payload = Map<String, dynamic>.from(response.data);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'Failed to place bid');
    }

    return InstantServiceBidModel.fromJson(
      Map<String, dynamic>.from(payload['data']),
    );
  }

  Future<InstantServiceBidModel> updateBid({
    required String instantServiceId,
    required String bidId,
    int? price,
    String? message,
    String? estimatedArrival,
  }) async {
    await _requireConnection();

    final response = await _dio.put(
      ApiEndpoints.instantServiceUpdateBid(instantServiceId, bidId),
      data: {
        if (price != null) "price": price,
        if (message != null) "message": message,
        if (estimatedArrival != null) "estimatedArrival": estimatedArrival,
      },
    );

    final payload = Map<String, dynamic>.from(response.data);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'Failed to update bid');
    }

    return InstantServiceBidModel.fromJson(
      Map<String, dynamic>.from(payload['data']),
    );
  }

  Future<List<InstantServiceBidModel>> getBids(String instantServiceId) async {
    await _requireConnection();

    final response = await _dio.get(ApiEndpoints.instantServiceBids(instantServiceId));
    final payload = Map<String, dynamic>.from(response.data);

    final List list = payload['data'] ?? [];
    return list
        .map((e) => InstantServiceBidModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Customer picks a winning bid. Requires status `bidding_open`.
  /// Transitions to `bid_selected`.
  Future<void> selectBid({
    required String instantServiceId,
    required String bidId,
  }) async {
    await _requireConnection();

    await _dio.post(
      ApiEndpoints.instantServiceSelectBid(instantServiceId),
      data: {"bidId": bidId},
    );
  }

  /// Pays the platform fee once a bid has been selected. Backend only
  /// accepts this while status is `bid_selected`. `transactionId` is
  /// required and must be non-empty.
  Future<void> confirmPayment({
    required String instantServiceId,
    String? paymentMethod,
    required String transactionId,
  }) async {
    await _requireConnection();

    await _dio.post(
      ApiEndpoints.instantServicePayment(instantServiceId),
      data: {
        if (paymentMethod != null && paymentMethod.trim().isNotEmpty)
          "paymentMethod": paymentMethod,
        "transactionId": transactionId,
      },
    );
  }

  /// The selected technician locks the job. Requires status `bid_selected`
  /// AND `paymentStatus == 'paid'` server-side.
  Future<void> acceptInstantService(String instantServiceId) async {
    await _requireConnection();

    await _dio.post(ApiEndpoints.instantServiceAccept(instantServiceId));
  }

  Future<void> completeInstantService(String instantServiceId) async {
    await _requireConnection();

    await _dio.post(ApiEndpoints.instantServiceComplete(instantServiceId));
  }

  /// Client rates the selected technician of a completed instant service.
  /// The API answers 409 when this job was already reviewed.
  Future<void> submitReview({
    required String instantServiceId,
    required int rating,
    String? review,
  }) async {
    await _requireConnection();

    await _dio.post(
      ApiEndpoints.review,
      data: {
        "instantService": instantServiceId,
        "rating": rating,
        if (review != null && review.trim().isNotEmpty) "review": review.trim(),
      },
    );
  }

  /// Whether [userId] already reviewed this instant service.
  Future<bool> hasReviewed(String instantServiceId, String userId) async {
    await _requireConnection();

    final response = await _dio.get(
      ApiEndpoints.review,
      queryParameters: {"instantServiceId": instantServiceId},
    );
    final payload = Map<String, dynamic>.from(response.data);
    final List list = payload['data'] ?? [];
    return list.whereType<Map>().any((review) {
      final employer = review['employer'];
      final employerId = employer is Map ? employer['_id']?.toString() : employer?.toString();
      return employerId == userId;
    });
  }

  /// Complaint about this job, sent to support.
  Future<void> submitComplaint({
    required String instantServiceId,
    required String title,
    required String reason,
  }) async {
    await _requireConnection();

    await _dio.post(
      ApiEndpoints.complain,
      data: {
        "instantService": instantServiceId,
        "title": title.trim(),
        "reason": reason.trim(),
      },
    );
  }

  Future<void> cancelInstantService(
    String instantServiceId, {
    String reason = '',
  }) async {
    await _requireConnection();

    await _dio.post(
      ApiEndpoints.instantServiceCancel(instantServiceId),
      data: {if (reason.trim().isNotEmpty) "reason": reason},
    );
  }
}
