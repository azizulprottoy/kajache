import 'package:kaj_ache/core/error/api_error.dart';
import 'package:get/get.dart';

import 'package:kaj_ache/core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../model/instant_service_model.dart';
import '../repository/instant_service_repository.dart';

/// Controller for the customer's own instant-service list.
/// Mirrors `lib/features/my_bookings/controller/my_booking_controller.dart`.
class MyInstantServicesController extends GetxController {
  final InstantServiceRepository repository = InstantServiceRepository();

  final isLoading = false.obs;
  final instantServices = <InstantServiceModel>[].obs;

  // ── Paging (API returns 50 per page) ────────────────────────────────────────
  static const _pageSize = 50;
  int _page = 1;
  final total = 0.obs;
  final isLoadingMore = false.obs;

  bool get hasMore => instantServices.length < total.value;

  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore.value || isLoading.value) return;
    try {
      isLoadingMore.value = true;
      final result =
          await repository.getMyInstantServicesPage(page: _page + 1, limit: _pageSize);
      if (isClosed) return;
      _page += 1;
      total.value = result.total;
      final known = instantServices.map((e) => e.id).toSet();
      instantServices.addAll(result.items.where((e) => !known.contains(e.id)));
      if (result.items.isEmpty) total.value = instantServices.length;
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
    } finally {
      if (!isClosed) isLoadingMore.value = false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    fetchInstantServices();
  }

  Future<void> fetchInstantServices() async {
    try {
      isLoading.value = true;
      final result =
          await repository.getMyInstantServicesPage(limit: _pageSize);
      _page = 1;
      total.value = result.total;
      instantServices.assignAll(result.items);
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
    } finally {
      isLoading.value = false;
    }
  }
}
