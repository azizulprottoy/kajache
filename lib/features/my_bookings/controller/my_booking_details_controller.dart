import 'dart:async';

import 'package:kaj_ache/core/utils/app_services.dart';
import 'package:get/get.dart';

import '../../home/models/available_booking_response_model.dart';
import '../../../core/utils/translation_keys.dart';
import '../../payments/models/coupon_model.dart';
import '../../payments/models/payment_method_model.dart';
import '../../payments/repository/payment_repository.dart';
import '../repository/my_booking_repository.dart';
import '../../booking/repository/booking_repository.dart';
import '../../booking/view/widgets/system_fee_payment_dialog.dart';
import '../../payments/gateway/gateway_checkout.dart';
import '../../payments/gateway/gateway_models.dart';
import '../../payments/gateway/gateway_repository.dart';

class MyBookingDetailsController extends GetxController {
  final MyBookingRepository repository = MyBookingRepository();
  final PaymentRepository _paymentRepository = PaymentRepository();

  final isLoading = false.obs;
  final isBookingTechnician = false.obs;
  final isCompletingTask = false.obs;
  final isSubmittingServiceReview = false.obs;
  final isSubmittingProviderRating = false.obs;
  final isSubmittingComplaint = false.obs;
  final isSubmittingPayment = false.obs;
  final isPublishingDraft = false.obs;
  final booking = Rxn<AvailableBookingModel>();
  final selectedBidder = Rxn<BookingBidModel>();

  final selectedPaymentMethod = Rxn<PaymentMethodModel>();
  final paymentMethodsList = <PaymentMethodModel>[].obs;
  final isLoadingPaymentMethods = false.obs;

  /// Online gateways (EPS / bKash). When one is selected it takes priority
  /// over [selectedPaymentMethod]; picking a manual method clears it.
  final availableGateways = <PaymentGateway>[].obs;
  final selectedGateway = Rxn<PaymentGateway>();

  // ── Coupon ──────────────────────────────────────────────────────────────────
  final coupons = <CouponModel>[].obs;
  final appliedCoupon = Rxn<CouponModel>();
  final couponError = ''.obs;
  final isLoadingCoupons = false.obs;

  int get discountAmount {
    final coupon = appliedCoupon.value;
    if (coupon == null) return 0;
    final base = basePaymentAmount;
    return coupon.discountFor(base).clamp(0, base);
  }

  int get basePaymentAmount {
    final b = booking.value;
    if (b == null) return 0;
    // Platform fee (bookingFee) was paid up front; only the job price is due
    return b.selectedBid?.price ?? 0;
  }

  int get finalPaymentAmount => basePaymentAmount - discountAmount;

  void applyCoupon(String code) {
    final trimmed = code.trim().toUpperCase();
    final match = coupons.cast<CouponModel?>().firstWhere(
      (c) => c?.code.toUpperCase() == trimmed,
      orElse: () => null,
    );
    if (match == null || !match.isValid) {
      couponError.value = TKeys.invalidCoupon.tr;
      appliedCoupon.value = null;
    } else {
      appliedCoupon.value = match;
      couponError.value = '';
    }
  }

  void removeCoupon() {
    appliedCoupon.value = null;
    couponError.value = '';
  }

  String bookingId = '';
  bool _openPaymentOnLoad = false;

  String get _paymentStatus =>
      booking.value?.paymentStatus.trim().toLowerCase() ?? '';

  /// Payment is still owed; choosing cash counts as settled until the technician confirms receipt.
  bool get isPaymentDue =>
      booking.value?.status.trim().toLowerCase() == 'bid_selected' &&
      _paymentStatus != 'paid' &&
      _paymentStatus != 'cash_pending';

  /// Customer chose cash and the technician hasn't confirmed receiving it yet.
  bool get isCashPending => _paymentStatus == 'cash_pending';

  String? get assignedTechnicianId {
    final bids = booking.value?.bids ?? [];
    for (final bid in bids) {
      if (bid.status.trim().toLowerCase() == 'selected') {
        return bid.providerId;
      }
    }
    return null;
  }

  String? get selectedBidId {
    final ref = booking.value?.selectedBidRef?.trim() ?? '';
    if (ref.isNotEmpty) return ref;
    return booking.value?.selectedBid?.id;
  }

  String get _status => booking.value?.status.trim().toLowerCase() ?? '';

  /// The API only completes a started job that has been paid (online, or
  /// cash the technician confirmed receiving) — same rule as the web.
  bool get canComplete =>
      selectedBidId != null &&
      _status == 'in_progress' &&
      (_paymentStatus == 'paid' || (booking.value?.cashReceived ?? false));

  /// Started, but the payment isn't settled yet, so it can't be completed.
  bool get isAwaitingPaymentToComplete =>
      _status == 'in_progress' && !canComplete;

  /// Cancellation is locked once a technician has bid (web: same note).
  bool get isCancellationLocked =>
      _status == 'bidding_open' &&
      selectedBidId == null &&
      ((booking.value?.bids.isNotEmpty ?? false) ||
          (booking.value?.bidsCount ?? 0) > 0);

  /// Report is available once the job has started (web: in_progress or completed).
  bool get canReport =>
      assignedTechnicianId != null &&
      (_status == 'in_progress' || _status == 'completed');

  // ── Auto-refresh ────────────────────────────────────────────────────────────
  // Like the web, reload every 8s while the technician can still act on the
  // booking (bids, start job, cash receipt). Silent: no spinner, no errors.
  static const _refreshInterval = Duration(seconds: 8);
  static const _noRefreshStatuses = {'completed', 'cancelled', 'draft'};
  Timer? _refreshTimer;
  bool _isRefreshing = false;

  void _syncAutoRefresh() {
    final live = !isClosed &&
        _status.isNotEmpty &&
        !_noRefreshStatuses.contains(_status);
    if (live) {
      _refreshTimer ??=
          Timer.periodic(_refreshInterval, (_) => _silentRefresh());
    } else {
      _refreshTimer?.cancel();
      _refreshTimer = null;
    }
  }

  Future<void> _silentRefresh() async {
    if (_isRefreshing || isClosed || isLoading.value || bookingId.isEmpty) {
      return;
    }
    _isRefreshing = true;
    try {
      final result = await repository.getBooking(bookingId);
      if (isClosed) return;
      booking.value = result;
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
      bookingId = arguments.trim();
    } else if (arguments is Map) {
      bookingId = arguments['bookingId']?.toString().trim() ?? '';
      _openPaymentOnLoad = arguments['openSystemFee'] == true;
    }

    if (bookingId.isEmpty) {
      return;
    }

    fetchBooking().then((_) {
      // Opened from the list's "Place online" button
      if (_openPaymentOnLoad && isDraft && !isClosed) publishDraft();
    });
    _fetchPaymentMethods();
    _fetchGateways();
    _fetchCoupons();
  }

  Future<void> _fetchGateways() async {
    final gateways = await GatewayRepository().availableGateways();
    if (isClosed) return;
    availableGateways.assignAll(gateways);
    // Same default as the web checkout: EPS if available, else bKash.
    if (gateways.isNotEmpty) selectedGateway.value = gateways.first;
  }

  /// Pays the booking fee + selected bid through [selectedGateway].
  /// The coupon, if any, is re-validated by the server.
  Future<bool> payBookingOnline() async {
    final gateway = selectedGateway.value;
    if (gateway == null || !isPaymentDue || isSubmittingPayment.value) {
      return false;
    }
    isSubmittingPayment.value = true;
    try {
      final status = await GatewayCheckout.pay(
        gateway: gateway,
        purpose: GatewayPurpose.bookingFee,
        refId: bookingId,
        couponCode: appliedCoupon.value?.code,
      );
      await fetchBooking();
      return status == GatewayPaymentStatus.success;
    } finally {
      if (!isClosed) isSubmittingPayment.value = false;
    }
  }

  Future<void> _fetchCoupons() async {
    isLoadingCoupons.value = true;
    try {
      final list = await _paymentRepository.getCoupons();
      coupons.assignAll(list);
    } catch (_) {
    } finally {
      if (!isClosed) isLoadingCoupons.value = false;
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

  Future<void> fetchBooking() async {
    if (bookingId.isEmpty) return;

    try {
      isLoading.value = true;

      final result = await repository.getBooking(bookingId);
      if (isClosed) return;
      booking.value = result;
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      if (!isClosed) {
        isLoading.value = false;
        _syncAutoRefresh();
      }
    }
  }

  void viewBidder(BookingBidModel bid) {
    selectedBidder.value = bid;
  }

  void clearSelectedBidder() {
    selectedBidder.value = null;
  }

  Future<bool> bookTechnician(BookingBidModel bid) async {
    if (bookingId.isEmpty || bid.id.isEmpty) {
      return false;
    }

    if (isBookingTechnician.value) return false;

    try {
      isBookingTechnician.value = true;

      await repository.selectBid(
        bookingId: bookingId,
        bidId: bid.id,
      );
      await fetchBooking();

      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      isBookingTechnician.value = false;
    }
  }

  Future<bool> confirmBookingPayment({required String transactionId, bool isCash = false}) async {
    if (!isPaymentDue) {
      return false;
    }

    if (isSubmittingPayment.value) return false;

    try {
      isSubmittingPayment.value = true;
      await repository.confirmPayment(
        bookingId,
        paymentMethod: isCash ? 'cash' : (selectedPaymentMethod.value?.name ?? ''),
        transactionId: transactionId.trim(),
      );
      await fetchBooking();
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      isSubmittingPayment.value = false;
    }
  }

  bool get isDraft => booking.value?.status.trim().toLowerCase() == 'draft';

  /// Pays the bid placement fee so a saved draft opens for technician bids.
  Future<void> publishDraft() async {
    final current = booking.value;
    if (current == null || !isDraft || isPublishingDraft.value) return;

    final payment = await Get.dialog<SystemFeePaymentResult>(
      SystemFeePaymentDialog(systemFee: current.systemFee.toDouble()),
    );
    if (payment == null) return;

    final gateway = payment.gateway;
    if (gateway != null) {
      isPublishingDraft.value = true;
      try {
        final status = await GatewayCheckout.pay(
          gateway: gateway,
          purpose: GatewayPurpose.systemFee,
          refId: bookingId,
        );
        await fetchBooking();
        if (status == GatewayPaymentStatus.success) {
          AppServices.showSuccess(
            TKeys.bookingSubmittedMsg.tr,
            title: TKeys.success.tr,
          );
        }
      } finally {
        isPublishingDraft.value = false;
      }
      return;
    }

    try {
      isPublishingDraft.value = true;
      await BookingRepository().paySystemFee(
        bookingId,
        paymentMethod: payment.paymentMethod,
        transactionId: payment.transactionId,
      );
      await fetchBooking();
      AppServices.showSuccess(TKeys.bookingSubmittedMsg.tr, title: TKeys.success.tr);
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      isPublishingDraft.value = false;
    }
  }

  final isCancellingBid = false.obs;
  final isCancellingRequest = false.obs;

  bool get canCancelRequest => booking.value?.canCustomerCancel ?? false;

  /// Cancels a draft / open request before any bids, like the web. The
  /// server refunds a paid system fee to the wallet.
  Future<void> cancelRequest() async {
    final current = booking.value;
    if (current == null || !canCancelRequest || isCancellingRequest.value) {
      return;
    }
    final willRefund = current.systemFeePaid && !current.systemFeeRefunded;
    final confirmed = await AppServices.showConfirm(
      title: TKeys.cancelRequestTitle.tr,
      message: willRefund
          ? TKeys.cancelRefundNote.trParams({'fee': '${current.systemFee}'})
          : TKeys.actionCannotBeUndone.tr,
      confirmText: TKeys.yesCancelIt.tr,
      cancelText: TKeys.keepIt.tr,
      destructive: true,
    );
    if (confirmed != true) return;

    isCancellingRequest.value = true;
    try {
      await repository.cancelBooking(bookingId,
          reason: 'Cancelled by customer');
      await fetchBooking();
      AppServices.showSuccess(TKeys.requestCancelled.tr,
          title: TKeys.success.tr);
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      if (!isClosed) isCancellingRequest.value = false;
    }
  }

  Future<bool> cancelBid({String reason = ''}) async {
    if (isCancellingBid.value) return false;
    isCancellingBid.value = true;
    try {
      await repository.cancelBid(bookingId, reason: reason);
      await fetchBooking();
      AppServices.showSuccess(TKeys.bookingCancelledMsg.tr,
          title: TKeys.success.tr);
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      isCancellingBid.value = false;
    }
  }

  Future<bool> completeTask() async {
    if (bookingId.isEmpty) {
      return false;
    }

    if (_status != 'in_progress') {
      AppServices.showWarning(
        TKeys.onlyInProgressCanComplete.tr,
        title: TKeys.unableToComplete.tr,
      );
      return false;
    }

    if (!canComplete) {
      AppServices.showWarning(
        TKeys.payBeforeCompleteMsg.tr,
        title: TKeys.unableToComplete.tr,
      );
      return false;
    }

    if (isCompletingTask.value) return false;

    try {
      isCompletingTask.value = true;

      await repository.completeBooking(bookingId);
      await fetchBooking();

      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      isCompletingTask.value = false;
    }
  }

  Future<bool> submitServiceReview({
    required int rating,
    required String review,
  }) async {
    final currentBooking = booking.value;
    if (currentBooking == null ||
        currentBooking.status.trim().toLowerCase() != 'completed' ||
        currentBooking.serviceRated ||
        isSubmittingServiceReview.value) {
      return false;
    }

    try {
      isSubmittingServiceReview.value = true;
      await repository.submitServiceReview(
        bookingId: bookingId,
        rating: rating,
        review: review.trim(),
      );
      await fetchBooking();
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      isSubmittingServiceReview.value = false;
    }
  }

  Future<bool> submitProviderRating({
    required int rating,
    String? comment,
  }) async {
    final currentBooking = booking.value;
    if (currentBooking == null ||
        currentBooking.status.trim().toLowerCase() != 'completed' ||
        currentBooking.providerRated ||
        isSubmittingProviderRating.value) {
      return false;
    }

    try {
      isSubmittingProviderRating.value = true;
      await repository.submitProviderRating(
        bookingId: bookingId,
        rating: rating,
        comment: comment,
      );
      await fetchBooking();
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      isSubmittingProviderRating.value = false;
    }
  }

  Future<bool> submitComplaint({
    required String title,
    required String reason,
  }) async {
    final technicianId = assignedTechnicianId;

    if (technicianId == null || technicianId.isEmpty) {
      return false;
    }

    if (isSubmittingComplaint.value) return false;

    try {
      isSubmittingComplaint.value = true;
      await repository.submitComplaint(
        complainAgainst: technicianId,
        title: title.trim(),
        reason: reason.trim(),
      );
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      isSubmittingComplaint.value = false;
    }
  }
}
