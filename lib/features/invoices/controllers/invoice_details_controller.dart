import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';

import '../../../core/error/api_error.dart';
import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../models/invoice_model.dart';
import '../repository/invoice_repository.dart';
import '../views/invoice_preview_page.dart';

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
  final isDownloading = false.obs;
  final isOpeningPreview = false.obs;

  String _fileName(InvoiceModel inv) {
    final base = inv.invoiceNumber.trim().isNotEmpty ? inv.invoiceNumber.trim() : inv.id;
    return '${base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}.pdf';
  }

  /// Downloads GET /invoice/:id/pdf (auth via the API client) and lets the
  /// user pick where to save it with the system "Save as" dialog.
  Future<void> downloadPdf() async {
    final inv = invoice.value;
    if (inv == null || inv.id.isEmpty || isDownloading.value) return;
    isDownloading.value = true;
    try {
      final bytes = await repository.downloadInvoicePdf(inv.id);
      final savedTo = await FilePicker.platform.saveFile(
        dialogTitle: TKeys.invoiceDownloadPdf.tr,
        fileName: _fileName(inv),
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );
      if (savedTo == null) return; // user closed the dialog
      AppServices.showSuccess(
        TKeys.invoicePdfSaved.tr,
        title: TKeys.success.tr,
      );
    } catch (e) {
      AppServices.showApiError(e, fallback: TKeys.invoiceFileFailed.tr);
    } finally {
      if (!isClosed) isDownloading.value = false;
    }
  }

  /// Printable version (GET /invoice/:id/html) in an in-app preview.
  Future<void> openPreview() async {
    final inv = invoice.value;
    if (inv == null || inv.id.isEmpty || isOpeningPreview.value) return;
    isOpeningPreview.value = true;
    try {
      final html = await repository.getInvoiceHtml(inv.id);
      if (isClosed) return;
      await Get.to(() => InvoicePreviewPage(
            title: inv.invoiceNumber.isNotEmpty
                ? inv.invoiceNumber
                : TKeys.invoiceDetails.tr,
            html: html,
          ));
    } catch (e) {
      AppServices.showApiError(e, fallback: TKeys.invoiceFileFailed.tr);
    } finally {
      if (!isClosed) isOpeningPreview.value = false;
    }
  }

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
