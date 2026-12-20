import 'package:kaj_ache/core/error/api_error.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../model/recruitment_request_model.dart';
import '../repository/recruitment_request_repository.dart';

class MyRecruitmentRequestsController extends GetxController {
  final RecruitmentRequestRepository repository = RecruitmentRequestRepository();

  final isLoading = false.obs;
  final requests = <RecruitmentRequestModel>[].obs;

  // ── Paging (API returns 50 per page) ────────────────────────────────────────
  static const _pageSize = 50;
  int _page = 1;
  final total = 0.obs;
  final isLoadingMore = false.obs;

  bool get hasMore => requests.length < total.value;

  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore.value || isLoading.value) return;
    try {
      isLoadingMore.value = true;
      final result =
          await repository.getMyRecruitmentRequestsPage(page: _page + 1, limit: _pageSize);
      if (isClosed) return;
      _page += 1;
      total.value = result.total;
      final known = requests.map((e) => e.id).toSet();
      requests.addAll(result.items.where((e) => !known.contains(e.id)));
      if (result.items.isEmpty) total.value = requests.length;
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
    } finally {
      if (!isClosed) isLoadingMore.value = false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    fetchRequests();
  }

  Future<void> fetchRequests() async {
    try {
      isLoading.value = true;
      final result =
          await repository.getMyRecruitmentRequestsPage(limit: _pageSize);
      _page = 1;
      total.value = result.total;
      requests.assignAll(result.items);
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
    } finally {
      isLoading.value = false;
    }
  }
}
