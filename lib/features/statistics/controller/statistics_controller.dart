import 'package:kaj_ache/core/error/api_error.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../../home/models/available_booking_response_model.dart';
import '../repository/statistics_repository.dart';

class StatisticsController extends GetxController {
  final StatisticsRepository _repository = Get.find<StatisticsRepository>();

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<ProviderBidModel> acceptedBookings =
      <ProviderBidModel>[].obs;
  final RxSet<String> processingBookingIds = <String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    fetchAcceptedBookings();
  }

  Future<void> fetchAcceptedBookings() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      acceptedBookings.assignAll(
        await _repository.getAcceptedBookings(),
      );
    } catch (error) {
      errorMessage.value =
          apiErrorMessage(error);
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  bool isProcessing(String bookingId) =>
      processingBookingIds.contains(bookingId);

  bool _isBidSelected(ProviderBidModel booking) =>
      booking.bookingStatus.trim().toLowerCase() == 'bid_selected';

  /// API confirmJobAcceptance: bid_selected AND payment 'paid'/'cash_pending'
  /// (web TechnicianGigDetailsView canStart).
  bool canMakeInProgress(ProviderBidModel booking) =>
      _isBidSelected(booking) && booking.isPaymentReady;

  /// Selected, but the customer hasn't paid yet.
  bool isAwaitingPayment(ProviderBidModel booking) =>
      _isBidSelected(booking) && !booking.isPaymentReady;

  bool isReassignmentOffer(ProviderBidModel booking) =>
      booking.status.trim().toLowerCase() == 'pending_reassignment';

  bool isInProgress(ProviderBidModel booking) =>
      booking.bookingStatus.trim().toLowerCase() == 'in_progress';

  Future<void> confirmMakeInProgress(
    ProviderBidModel booking,
  ) async {
    if (!canMakeInProgress(booking) ||
        isProcessing(booking.bookingId)) {
      return;
    }

    final confirmed = await AppServices.showConfirm(
      title: TKeys.startBookingConfirm.tr,
      message: TKeys.startJobConfirmMsg.tr,
      confirmText: TKeys.startJob.tr,
      cancelText: TKeys.cancel.tr,
    );

    if (confirmed == true) {
      await makeInProgress(booking);
    }
  }

  Future<void> makeInProgress(ProviderBidModel booking) async {
    final bookingId = booking.bookingId.trim();
    if (bookingId.isEmpty ||
        !canMakeInProgress(booking) ||
        isProcessing(bookingId)) {
      return;
    }

    processingBookingIds.add(bookingId);
    try {
      await _repository.makeBookingInProgress(bookingId);
      await fetchAcceptedBookings();

      AppServices.showSuccess(TKeys.jobStartedMsg.tr, title: TKeys.success.tr);
    } catch (error) {
      AppServices.showError(apiErrorMessage(error), title: TKeys.error.tr);
      // Payment state may have changed; show the current state
      await fetchAcceptedBookings();
    } finally {
      processingBookingIds.remove(bookingId);
    }
  }
}
