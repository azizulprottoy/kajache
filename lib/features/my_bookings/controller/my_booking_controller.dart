import 'package:kaj_ache/core/utils/app_services.dart';
import 'package:get/get.dart';

import '../model/my_booking_model.dart';
import '../repository/my_booking_repository.dart';

class MyBookingController extends GetxController {
  final MyBookingRepository repository = MyBookingRepository();

  final isLoading = false.obs;

  final bookings = <MyBookingModel>[].obs;

  /// Same tabs and grouping as the web dashboard: all / active / draft / completed.
  final filterTab = 'all'.obs;

  static const _notActive = {'completed', 'cancelled', 'draft'};

  String _statusOf(MyBookingModel b) => b.status.trim().toLowerCase();

  bool _isActive(MyBookingModel b) => !_notActive.contains(_statusOf(b));

  int get activeCount => bookings.where(_isActive).length;
  int get draftCount => bookings.where((b) => _statusOf(b) == 'draft').length;
  int get completedCount =>
      bookings.where((b) => _statusOf(b) == 'completed').length;

  List<MyBookingModel> get filteredBookings {
    switch (filterTab.value) {
      case 'active':
        return bookings.where(_isActive).toList();
      case 'draft':
        return bookings.where((b) => _statusOf(b) == 'draft').toList();
      case 'completed':
        return bookings.where((b) => _statusOf(b) == 'completed').toList();
      default:
        return bookings.toList();
    }
  }

  void setFilter(String tab) => filterTab.value = tab;

  @override
  void onInit() {
    super.onInit();

    fetchBookings();
  }

  Future<void> fetchBookings() async {
    try {
      isLoading.value = true;

      final result = await repository.getMyBookings();

      bookings.assignAll(result);
      // The drafts tab disappears once there are none (web does the same)
      if (filterTab.value == 'draft' && draftCount == 0) filterTab.value = 'all';
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      isLoading.value = false;
    }
  }
}
