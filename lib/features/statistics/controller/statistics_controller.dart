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

  bool canMakeInProgress(ProviderBidModel booking) =>
      booking.bookingStatus.trim().toLowerCase() == 'bid_selected';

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
      message: 'The booking status will be changed to in progress.',
      confirmText: TKeys.makeInProgress.tr,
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

      AppServices.showSuccess('Booking is now in progress.', title: 'Success');
    } catch (error) {
      AppServices.showError(apiErrorMessage(error), title: TKeys.error.tr);
    } finally {
      processingBookingIds.remove(bookingId);
    }
  }
}
