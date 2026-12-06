import 'package:get/get.dart';

import '../controllers/invoice_details_controller.dart';
import '../controllers/invoice_list_controller.dart';
import '../repository/invoice_repository.dart';

class InvoiceListBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<InvoiceRepository>(() => InvoiceRepository(), fenix: true);
    Get.lazyPut<InvoiceListController>(() => InvoiceListController());
  }
}

class InvoiceDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<InvoiceRepository>(() => InvoiceRepository(), fenix: true);
    Get.lazyPut<InvoiceDetailsController>(() => InvoiceDetailsController());
  }
}
