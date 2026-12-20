import 'package:kaj_ache/core/error/api_error.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:html_editor_enhanced/html_editor.dart';

import 'package:kaj_ache/core/utils/app_services.dart';
import 'package:kaj_ache/shared/widgets/app_image_picker.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/network/geo_repository.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../home/models/category_response_model.dart';
import '../../home/repository/home_repository.dart';
import '../../main/controller/main_controller.dart';
import '../model/instant_service_model.dart';
import '../repository/instant_service_repository.dart';

/// Controller for the create/post form of an Instant Service.
///
/// Mirrors `lib/features/booking/controller/booking_controller.dart` but the
/// job is simpler — a single-page form with title, details, a price range
/// (priceMin/priceMax) instead of a single max budget, and an optional
/// schedule. Payment does NOT happen here — bidding opens immediately and
/// the fee is paid only after the customer selects a winning bid.
class InstantServiceController extends GetxController {
  final formKey = GlobalKey<FormState>();

  final InstantServiceRepository repository = InstantServiceRepository();

  final isLoading = false.obs;

  /// API limits (see API_Server src/utils/jobRequest.js TEXT_LIMITS).
  static const int titleMaxLength = 150;
  static const int detailsMaxLength = 5000;
  static const int addressMaxLength = 300;
  static const int maxAmount = 10000000;

  /// Optional category, like the website's post form.
  final categories = <CategoryModel>[].obs;
  final selectedCategoryId = RxnString();

  final titleController = TextEditingController();
  final detailsEditorController = HtmlEditorController();
  final priceMinController = TextEditingController();
  final priceMaxController = TextEditingController();
  final addressController = TextEditingController();
  /// District comes from the /districts list (same dropdown as the web).
  final districts = <GeoModel>[].obs;
  final selectedDistrict = RxnString();
  final dateController = TextEditingController();

  final RxnDouble pickedLat = RxnDouble();
  final RxnDouble pickedLng = RxnDouble();

  /// Optional cover photo submitted alongside the post.
  final pickedImage = Rxn<File>();

  RxnString selectedTime = RxnString();

  final timeSlots = const [
    '09:00 AM',
    '11:00 AM',
    '01:00 PM',
    '03:00 PM',
    '05:00 PM',
    '07:00 PM',
  ];

  @override
  void onInit() {
    super.onInit();

    // Block technicians from posting instant service requests.
    final mainCtrl = Get.find<MainController>();
    if (mainCtrl.isServiceProvider) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.back();
        AppServices.showError(TKeys.techniciansCannotPost.tr, title: TKeys.error.tr);
      });
      return;
    }

    _fetchCategories();
    _fetchDistricts();
  }

  Future<void> _fetchDistricts() async {
    try {
      final list = await GeoRepository().getDistricts();
      if (!isClosed) districts.assignAll(list);
    } catch (_) {
      // Non-fatal: the district is optional
    }
  }

  Future<void> _fetchCategories() async {
    try {
      categories.assignAll(await HomeRepository().getCategories());
    } catch (_) {
      // Non-fatal: the category is optional
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    priceMinController.dispose();
    priceMaxController.dispose();
    addressController.dispose();
    dateController.dispose();
    super.onClose();
  }

  /// Returns true when the HTML editor's output is effectively empty (some
  /// editors return an empty wrapper like `<p><br></p>` for a blank editor).
  bool _isDetailsHtmlEmpty(String html) {
    final stripped = html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', '')
        .trim();
    return stripped.isEmpty;
  }

  /// Camera or files, chosen in a bottom sheet
  Future<void> pickCoverImage() async {
    final picked = await AppImagePicker.pickOne(quality: 85);
    if (picked != null) pickedImage.value = picked;
  }

  Future<void> pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      dateController.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      update();
    }
  }

  Future<void> submitInstantService() async {
    if (isLoading.value) return;
    if (!(formKey.currentState?.validate() ?? false)) return;

    final priceMin = int.tryParse(priceMinController.text.trim()) ?? 0;
    final priceMax = int.tryParse(priceMaxController.text.trim()) ?? 0;

    // Same as the web: both prices must be above zero
    if (priceMin <= 0 || priceMax <= 0) {
      AppServices.showWarning(TKeys.enterPrice.tr, title: TKeys.validation.tr);
      return;
    }

    if (priceMin > priceMax) {
      AppServices.showWarning(TKeys.invalidPriceRangeError.tr, title: TKeys.validation.tr);
      return;
    }

    isLoading.value = true;
    final detailsHtml = (await detailsEditorController.getText()).trim();
    final detailsError = _isDetailsHtmlEmpty(detailsHtml)
        ? TKeys.describeProblemError.tr
        : detailsHtml.length > detailsMaxLength
            ? TKeys.detailsTooLong.trParams({'max': '$detailsMaxLength'})
            : null;
    if (detailsError != null) {
      isLoading.value = false;
      AppServices.showWarning(detailsError, title: TKeys.validation.tr);
      return;
    }

    try {

      /// CREATE INSTANT SERVICE (no payment yet — bidding opens right away;
      /// payment happens after the client selects a winning bid).
      await repository.createInstantService(
        title: titleController.text.trim(),
        details: detailsHtml,
        category: selectedCategoryId.value,
        priceMin: priceMin,
        priceMax: priceMax,
        location: InstantServiceLocationModel(
          address: addressController.text.trim(),
          // Empty city is omitted; the backend defaults it to Dhaka
          city: '',
          district: selectedDistrict.value ?? '',
          lat: pickedLat.value,
          lng: pickedLng.value,
        ),
        schedule: InstantServiceScheduleModel(
          date: dateController.text.trim(),
          time: selectedTime.value ?? '',
        ),
        imageFile: pickedImage.value,
      );

      await Get.dialog(
        AppDialog(
          title: TKeys.instantServiceSubmitted.tr,
          message: TKeys.instantServiceSubmittedMsg.tr,
          yesText: TKeys.myInstantServices.tr,
          onYes: () {
            Get.back();
            Get.until((r) => r.settings.name == AppRoutes.main);
            Get.toNamed(AppRoutes.myInstantServices);
          },
          onClose: () {
            Get.back();
            Get.until((r) => r.settings.name == AppRoutes.main);
            Get.toNamed(AppRoutes.myInstantServices);
          },
        ),
        barrierDismissible: false,
      );
    } catch (e) {
      AppServices.showError(apiErrorMessage(e), title: TKeys.error.tr);
    } finally {
      isLoading.value = false;
    }
  }
}
