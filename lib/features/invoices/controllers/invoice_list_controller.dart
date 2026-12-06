import 'package:get/get.dart';

import '../../../core/error/api_error.dart';
import '../../../core/utils/app_services.dart';
import '../models/invoice_model.dart';
import '../repository/invoice_repository.dart';

class InvoiceListController extends GetxController {
  static const int _pageSize = 20;

  final InvoiceRepository repository = Get.isRegistered<InvoiceRepository>()
      ? Get.find<InvoiceRepository>()
      : InvoiceRepository();

  final invoices = <InvoiceModel>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final hasMore = true.obs;
  final errorMessage = RxnString();
  final loadMoreError = false.obs;

  int _page = 1;

  @override
  void onInit() {
    super.onInit();
    fetchInvoices();
  }

  /// Loads (or reloads) the first page.
  Future<void> fetchInvoices() async {
    final showSpinner = invoices.isEmpty;
    if (showSpinner) isLoading.value = true;
    errorMessage.value = null;
    loadMoreError.value = false;
    try {
      final result = await repository.getMyInvoices(page: 1, limit: _pageSize);
      _page = result.page;
      hasMore.value = result.hasMore;
      invoices.assignAll(result.invoices);
    } catch (e) {
      if (invoices.isEmpty) {
        errorMessage.value = apiErrorMessage(e);
      } else {
        // Pull-to-refresh failed: keep the current list, just notify.
        AppServices.showApiError(e);
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    loadMoreError.value = false;
    try {
      final result = await repository.getMyInvoices(
        page: _page + 1,
        limit: _pageSize,
      );
      _page = result.page;
      hasMore.value = result.hasMore;
      final known = invoices.map((e) => e.id).toSet();
      invoices.addAll(result.invoices.where((e) => !known.contains(e.id)));
    } catch (_) {
      loadMoreError.value = true;
    } finally {
      isLoadingMore.value = false;
    }
  }
}
