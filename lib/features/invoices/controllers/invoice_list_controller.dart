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

  /// Filters, same as the web (query params on GET /invoice/my).
  static const types = [
    'system_fee',
    'booking_fee',
    'instant_service_fee',
    'recruitment_fee',
    'subscription_fee',
  ];
  static const statuses = ['paid', 'partially_refunded', 'refunded'];
  final filterType = ''.obs;
  final filterStatus = ''.obs;

  bool get isFiltered => filterType.value.isNotEmpty || filterStatus.value.isNotEmpty;

  /// Applies new filters and reloads from page 1 (with the spinner).
  void setFilters({String? type, String? status}) {
    final nextType = type ?? filterType.value;
    final nextStatus = status ?? filterStatus.value;
    if (nextType == filterType.value && nextStatus == filterStatus.value) return;
    filterType.value = nextType;
    filterStatus.value = nextStatus;
    invoices.clear();
    hasMore.value = true;
    fetchInvoices();
  }

  void clearFilters() => setFilters(type: '', status: '');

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
    final type = filterType.value;
    final status = filterStatus.value;
    try {
      final result = await repository.getMyInvoices(
        page: 1,
        limit: _pageSize,
        paymentType: type,
        status: status,
      );
      // The filters changed while this page was loading: drop it.
      if (type != filterType.value || status != filterStatus.value) return;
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
      // A newer (re-filtered) load owns the spinner.
      if (type == filterType.value && status == filterStatus.value) {
        isLoading.value = false;
      }
    }
  }

  Future<void> loadMore() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    loadMoreError.value = false;
    try {
      final type = filterType.value;
      final status = filterStatus.value;
      final result = await repository.getMyInvoices(
        page: _page + 1,
        limit: _pageSize,
        paymentType: type,
        status: status,
      );
      if (type != filterType.value || status != filterStatus.value) return;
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
