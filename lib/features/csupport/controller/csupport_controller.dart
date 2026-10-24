import 'package:kaj_ache/core/error/api_error.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:kaj_ache/core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../model/csupport_model.dart';
import '../repository/csupport_repository.dart';

class CustomerSupportController extends GetxController {
  final CsupportRepository _repository = Get.find<CsupportRepository>();

  final formKey = GlobalKey<FormState>();
  final subjectController = TextEditingController();
  final messageController = TextEditingController();

  final RxBool isSubmitting = false.obs;
  final RxBool isLoadingFaqs = false.obs;
  final RxList<FaqModel> faqs = <FaqModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    _loadFaqs();
  }

  Future<void> _loadFaqs() async {
    isLoadingFaqs.value = true;
    try {
      faqs.assignAll(await _repository.getFaqs());
    } catch (_) {
    } finally {
      if (!isClosed) isLoadingFaqs.value = false;
    }
  }

  Future<void> submitSupport() async {
    if (!formKey.currentState!.validate()) return;

    isSubmitting.value = true;
    try {
      await _repository.submitTicket(
        title: subjectController.text.trim(),
        reason: messageController.text.trim(),
      );
      subjectController.clear();
      messageController.clear();
      AppServices.showSuccess(TKeys.supportSubmittedMsg.tr, title: TKeys.supportSubmitted.tr);
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
    } finally {
      if (!isClosed) isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    subjectController.dispose();
    messageController.dispose();
    super.onClose();
  }
}
