import 'package:kaj_ache/core/utils/app_services.dart';
import 'package:get/get.dart';

import '../home/models/available_booking_response_model.dart';
import 'booking_details_arguments.dart';
import '../../core/utils/translation_keys.dart';
import 'booking_details_repository.dart';
import '../my_bids/technician_access.dart';


class BookingDetailsController extends GetxController {
  final BookingDetailsRepository _repository =
      Get.find<BookingDetailsRepository>();

  final RxBool isLoading = true.obs;
  final RxBool isBidLoading = false.obs;
  final RxBool isMarkingCash = false.obs;
  final RxBool isCancellingBid = false.obs;
  final RxBool isRespondingReassignment = false.obs;
  final RxBool isStartingJob = false.obs;
  final Rxn<AvailableBookingModel> booking =
      Rxn<AvailableBookingModel>();

  late final String bookingId;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    bookingId =
        args is BookingDetailsArgument ? args.bookingId.trim() : '';
  }

  @override
  void onReady() {
    super.onReady();
    if (bookingId.isEmpty) {
      Get.back();
      return;
    }
    fetchBooking();
  }

  Future<void> fetchBooking() async {
    isLoading.value = true;
    try {
      booking.value = await _repository.getBooking(bookingId);
    } catch (error) {
      AppServices.showApiError(error);
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  Future<bool> submitBid({
    required double price,
    required String estimatedArrival,
    required String message,
  }) async {
    final current = booking.value;
    if (current == null) return false;

    isBidLoading.value = true;
    try {
      final ProviderBidModel savedBid;
      if (current.hasBid) {
        final bidId = current.myBidId;
        if (bidId == null || bidId.isEmpty) {
          throw Exception('Bid ID is missing.');
        }
        savedBid = await _repository.updateBid(
          bookingId: bookingId,
          bidId: bidId,
          price: price,
          estimatedArrival: estimatedArrival,
          message: message,
        );
      } else {
        savedBid = await _repository.placeBid(
          bookingId: bookingId,
          price: price,
          estimatedArrival: estimatedArrival,
          message: message,
        );
      }
      booking.value = current.withMyBid(savedBid);
      await fetchBooking();
      return true;
    } catch (error) {
      // Verification / subscription refusals point to Verify & Plan
      showBidError(error);
      return false;
    } finally {
      if (!isClosed) isBidLoading.value = false;
    }
  }

  Future<bool> cancelBid({required String reason}) async {
    if (isCancellingBid.value || reason.trim().isEmpty) return false;
    isCancellingBid.value = true;
    try {
      await _repository.cancelBid(bookingId, reason: reason);
      await fetchBooking();
      AppServices.showSuccess(TKeys.bidCancelledMsg.tr, title: TKeys.success.tr);
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      if (!isClosed) isCancellingBid.value = false;
    }
  }

  Future<bool> respondReassignment({required bool accept}) async {
    if (isRespondingReassignment.value) return false;
    isRespondingReassignment.value = true;
    try {
      await _repository.respondReassignment(bookingId, accept: accept);
      await fetchBooking();
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      if (!isClosed) isRespondingReassignment.value = false;
    }
  }

  /// Selected technician starts the job (API confirmJobAcceptance needs
  /// paymentStatus 'paid' or 'cash_pending').
  Future<void> confirmStartJob() async {
    final current = booking.value;
    if (current == null || isStartingJob.value) return;
    final ok = await AppServices.showConfirm(
      title: TKeys.startBookingConfirm.tr,
      message: TKeys.startJobConfirmMsg.tr,
      confirmText: TKeys.startJob.tr,
      cancelText: TKeys.cancel.tr,
    );
    if (ok != true) return;
    isStartingJob.value = true;
    try {
      await _repository.startJob(bookingId);
      await fetchBooking();
      AppServices.showSuccess(TKeys.jobStartedMsg.tr, title: TKeys.success.tr);
    } catch (e) {
      AppServices.showApiError(e);
      await fetchBooking();
    } finally {
      if (!isClosed) isStartingJob.value = false;
    }
  }

  Future<bool> markCashReceived() async {
    isMarkingCash.value = true;
    try {
      await _repository.markCashReceived(bookingId);
      await fetchBooking();
      AppServices.showSuccess(TKeys.cashReceivedConfirmed.tr, title: TKeys.success.tr);
      return true;
    } catch (e) {
      AppServices.showApiError(e);
      return false;
    } finally {
      if (!isClosed) isMarkingCash.value = false;
    }
  }
}
