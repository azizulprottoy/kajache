import 'dart:async';

import 'package:dio/dio.dart';
import 'package:kaj_ache/core/error/api_error.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:kaj_ache/core/utils/app_services.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/translation_keys.dart';
import '../../payments/gateway/gateway_checkout.dart';
import '../../payments/gateway/gateway_models.dart';
import '../../payments/gateway/gateway_repository.dart';
import '../../payments/models/payment_method_model.dart';
import '../../payments/repository/payment_repository.dart';
import '../model/instant_service_model.dart';
import '../repository/instant_service_repository.dart';

/// Controller for the customer's single instant-service details page.
///
/// Mirrors `lib/features/my_bookings/controller/my_booking_details_controller.dart`
/// closely: fetch details, list bids, select a winning bid, then — once
/// `status == 'bid_selected' && paymentStatus != 'paid'` — pay the platform
/// fee via a bottom sheet (reusing `PaymentRepository`/`PaymentMethodModel`),
/// then mark the job completed once `in_progress`, or cancel.
class MyInstantServiceDetailsController extends GetxController {
  final InstantServiceRepository repository = InstantServiceRepository();
  final PaymentRepository _paymentRepository = PaymentRepository();

  final isLoading = false.obs;
  final isSelectingBid = false.obs;
  final isSubmittingPayment = false.obs;
  final isCompletingTask = false.obs;
  final isCancelling = false.obs;
  final isSubmittingReview = false.obs;
  final isSubmittingComplaint = false.obs;

  /// Whether the client already rated this job's technician. Starts true so
  /// "Rate technician" stays hidden until the check comes back.
  final hasReviewed = true.obs;

  final instantService = Rxn<InstantServiceDetailsModel>();
  final selectedBidder = Rxn<InstantServiceBidModel>();

  final selectedPaymentMethod = Rxn<PaymentMethodModel>();
  final paymentMethodsList = <PaymentMethodModel>[].obs;
  final isLoadingPaymentMethods = false.obs;

  String instantServiceId = '';

  bool get isPaymentDue =>
      instantService.value?.status.trim().toLowerCase() == 'bid_selected' &&
      instantService.value?.paymentStatus.trim().toLowerCase() != 'paid';

  String get _currentUserId => Get.find<LocalStorageService>().read<String>('user_id') ?? '';

  bool get isOwner {
    final currentUserId = _currentUserId;
    return currentUserId.isNotEmpty && currentUserId == instantService.value?.clientId;
  }

  String get _status => instantService.value?.status.trim().toLowerCase() ?? '';

  /// The API lets the client cancel until the technician starts the job.
  bool get canCancel => isOwner && (_status == 'bidding_open' || _status == 'bid_selected');

  bool get isFeePaid => instantService.value?.paymentStatus.trim().toLowerCase() == 'paid';

  bool get canReview => isOwner && _status == 'completed' && !hasReviewed.value;

  int get platformFee => instantService.value?.platformFee ?? 0;

  InstantServiceBidModel? get selectedBid => instantService.value?.selectedBid;

  // ── Auto-refresh ────────────────────────────────────────────────────────────
  // Like the web, reload every 8s until the job is final, silently (no
  // spinner, no error toasts) so open sheets and typed text are untouched.
  static const _refreshInterval = Duration(seconds: 8);
  static const _finalStatuses = {'completed', 'cancelled'};
  Timer? _refreshTimer;
  bool _isRefreshing = false;

  void _syncAutoRefresh() {
    final s = _status;
    final live = !isClosed && s.isNotEmpty && !_finalStatuses.contains(s);
    if (live) {
      _refreshTimer ??=
          Timer.periodic(_refreshInterval, (_) => _silentRefresh());
    } else {
      _refreshTimer?.cancel();
      _refreshTimer = null;
    }
  }

  Future<void> _silentRefresh() async {
    if (_isRefreshing || isClosed || isLoading.value || instantServiceId.isEmpty) return;
    _isRefreshing = true;
    try {
      final result = await repository.getInstantService(instantServiceId);
      if (isClosed) return;
      instantService.value = result;
      _checkReviewed();
    } catch (_) {
      // Ignore: the next tick (or pull-to-refresh) tries again.
    } finally {
      _isRefreshing = false;
      _syncAutoRefresh();
    }
  }

  @override
  void onClose() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();

    final arguments = Get.arguments;

    if (arguments is String) {
      instantServiceId = arguments.trim();
    } else if (arguments is Map) {
      instantServiceId = arguments['id']?.toString().trim() ?? '';
    }

    if (instantServiceId.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppServices.showError(TKeys.jobIdMissing.tr, title: TKeys.error.tr);
      });
      return;
    }

    fetchInstantService();
    _fetchPaymentMethods();
    _fetchGateways();
  }

  /// Online gateways (EPS / bKash). When one is selected it takes priority
  /// over [selectedPaymentMethod]; picking a manual method clears it.
  final availableGateways = <PaymentGateway>[].obs;
  final selectedGateway = Rxn<PaymentGateway>();

  Future<void> _fetchGateways() async {
    final gateways = await GatewayRepository().availableGateways();
    if (isClosed) return;
    availableGateways.assignAll(gateways);
    if (gateways.isNotEmpty) selectedGateway.value = gateways.first;
  }

  /// Pays the platform fee through [selectedGateway].
  Future<bool> payInstantServiceOnline() async {
    final gateway = selectedGateway.value;
    if (gateway == null || isSubmittingPayment.value) return false;
    if (!isPaymentDue) {
      AppServices.showError(TKeys.paymentNotDue.tr, title: TKeys.error.tr);
      return false;
    }
    isSubmittingPayment.value = true;
    try {
      final status = await GatewayCheckout.pay(
        gateway: gateway,
        purpose: GatewayPurpose.instantServiceFee,
        refId: instantServiceId,
      );
      await fetchInstantService();
      return status == GatewayPaymentStatus.success;
    } finally {
      if (!isClosed) isSubmittingPayment.value = false;
    }
  }

  Future<void> _fetchPaymentMethods() async {
    isLoadingPaymentMethods.value = true;
    try {
      final methods = await _paymentRepository.getFeePaymentMethods();
      paymentMethodsList.assignAll(methods);
      if (methods.isNotEmpty) selectedPaymentMethod.value = methods.first;
    } catch (_) {
    } finally {
      if (!isClosed) isLoadingPaymentMethods.value = false;
    }
  }

  Future<void> fetchInstantService() async {
    if (instantServiceId.isEmpty) return;

    try {
      isLoading.value = true;
      final result = await repository.getInstantService(instantServiceId);
      if (isClosed) return;
      instantService.value = result;
      _checkReviewed();
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
    } finally {
      if (!isClosed) {
        isLoading.value = false;
        _syncAutoRefresh();
      }
    }
  }

  Future<void> _checkReviewed() async {
    if (!isOwner || _status != 'completed') return;
    try {
      hasReviewed.value = await repository.hasReviewed(instantServiceId, _currentUserId);
    } catch (_) {
      // Unknown: offer the button; a repeat review gets a 409 anyway
      hasReviewed.value = false;
    }
  }

  Future<bool> submitReview({required int rating, required String review}) async {
    if (isSubmittingReview.value) return false;

    try {
      isSubmittingReview.value = true;
      await repository.submitReview(
        instantServiceId: instantServiceId,
        rating: rating,
        review: review,
      );
      hasReviewed.value = true;
      return true;
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 409) hasReviewed.value = true;
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
      return false;
    } finally {
      isSubmittingReview.value = false;
    }
  }

  Future<bool> submitComplaint({required String title, required String reason}) async {
    if (isSubmittingComplaint.value) return false;

    try {
      isSubmittingComplaint.value = true;
      await repository.submitComplaint(
        instantServiceId: instantServiceId,
        title: title,
        reason: reason,
      );
      return true;
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
      return false;
    } finally {
      isSubmittingComplaint.value = false;
    }
  }

  void viewBidder(InstantServiceBidModel bid) {
    selectedBidder.value = bid;
  }

  void clearSelectedBidder() {
    selectedBidder.value = null;
  }

  Future<bool> selectBid(InstantServiceBidModel bid) async {
    if (instantServiceId.isEmpty || bid.id.isEmpty) {
      AppServices.showError(TKeys.jobIdMissing.tr, title: TKeys.error.tr);
      return false;
    }

    if (isSelectingBid.value) return false;

    try {
      isSelectingBid.value = true;
      await repository.selectBid(
        instantServiceId: instantServiceId,
        bidId: bid.id,
      );
      await fetchInstantService();
      return true;
    } catch (e) {
      // Someone else changed the job first (409): show its current state
      if (e is DioException && e.response?.statusCode == 409) fetchInstantService();
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
      return false;
    } finally {
      isSelectingBid.value = false;
    }
  }

  Future<bool> confirmInstantServicePayment({
    required String transactionId,
  }) async {
    if (!isPaymentDue) {
      AppServices.showError(TKeys.paymentNotDue.tr, title: TKeys.error.tr);
      return false;
    }

    if (transactionId.trim().isEmpty) {
      AppServices.showError(TKeys.transactionIdRequired.tr, title: TKeys.error.tr);
      return false;
    }

    if (isSubmittingPayment.value) return false;

    try {
      isSubmittingPayment.value = true;
      await repository.confirmPayment(
        instantServiceId: instantServiceId,
        paymentMethod: selectedPaymentMethod.value?.name,
        transactionId: transactionId.trim(),
      );
      await fetchInstantService();
      return true;
    } catch (e) {
      // Someone else changed the job first (409): show its current state
      if (e is DioException && e.response?.statusCode == 409) fetchInstantService();
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
      return false;
    } finally {
      isSubmittingPayment.value = false;
    }
  }

  Future<bool> completeInstantService() async {
    if (instantService.value?.status.trim().toLowerCase() != 'in_progress') {
      AppServices.showError(TKeys.onlyInProgressCanComplete.tr, title: TKeys.error.tr);
      return false;
    }

    if (isCompletingTask.value) return false;

    try {
      isCompletingTask.value = true;
      await repository.completeInstantService(instantServiceId);
      await fetchInstantService();
      return true;
    } catch (e) {
      // Someone else changed the job first (409): show its current state
      if (e is DioException && e.response?.statusCode == 409) fetchInstantService();
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
      return false;
    } finally {
      isCompletingTask.value = false;
    }
  }

  Future<bool> cancelInstantService({String reason = ''}) async {
    if (isCancelling.value) return false;

    try {
      isCancelling.value = true;
      await repository.cancelInstantService(instantServiceId, reason: reason);
      await fetchInstantService();
      AppServices.showSuccess(TKeys.instantServiceCancelled.tr, title: TKeys.success.tr);
      return true;
    } catch (e) {
      // Someone else changed the job first (409): show its current state
      if (e is DioException && e.response?.statusCode == 409) fetchInstantService();
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
      return false;
    } finally {
      isCancelling.value = false;
    }
  }
}
