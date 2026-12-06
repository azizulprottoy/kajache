import 'package:get/get.dart';

import '../../../core/error/api_error.dart';
import '../../../core/utils/translation_keys.dart';
import '../models/invoice_model.dart';
import '../repository/invoice_repository.dart';

/// Opened with `Get.toNamed(AppRoutes.invoiceDetails, arguments: ...)` where
/// the argument is an [InvoiceModel] (shown immediately, then refreshed), an
/// invoice id `String`, or a map `{'paymentId': '...'}`.
class InvoiceDetailsController extends GetxController {
  final InvoiceRepository repository = Get.isRegistered<InvoiceRepository>()
      ? Get.find<InvoiceRepository>()
      : InvoiceRepository();

  final invoice = Rxn<InvoiceModel>();
  final isLoading = false.obs;
  final errorMessage = RxnString();

  String? _invoiceId;
  String? _paymentId;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is InvoiceModel) {
      invoice.value = args;
      _invoiceId = args.id;
    } else if (args is String) {
      _invoiceId = args;
    } else if (args is Map) {
      _invoiceId = args['invoiceId']?.toString();
      _paymentId = args['paymentId']?.toString();
    }
    fetchInvoice();
  }

  Future<void> fetchInvoice() async {
    final id = _invoiceId;
    final paymentId = _paymentId;
    if ((id == null || id.isEmpty) && (paymentId == null || paymentId.isEmpty)) {
      errorMessage.value = TKeys.invoiceNotFound.tr;
      return;
    }

    if (invoice.value == null) isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = (id != null && id.isNotEmpty)
          ? await repository.getInvoice(id)
          : await repository.getInvoiceByPayment(paymentId!);
      invoice.value = result;
      _invoiceId = result.id;
    } catch (e) {
      // Keep showing the invoice passed from the list if the refresh fails.
      if (invoice.value == null) errorMessage.value = apiErrorMessage(e);
    } finally {
      isLoading.value = false;
    }
  }
}
