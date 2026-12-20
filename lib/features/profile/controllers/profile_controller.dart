import 'package:kaj_ache/core/utils/app_services.dart';
import 'package:kaj_ache/core/utils/translation_keys.dart';
import 'package:kaj_ache/app/routes/app_routes.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/app_image_picker.dart';
import '../../home/models/services_response_model.dart';
import '../../../core/utils/localized_text.dart';
import '../models/profile_model.dart';
import '../models/worker_profile_model.dart';
import '../../../core/network/geo_repository.dart';
import '../../../core/storage/local_storage_service.dart';
import '../repository/profile_repository.dart';

class ProfileController extends GetxController {
  final ProfileRepository _repository = ProfileRepository();

  final Rx<ProfileType> profileType = ProfileType.buyer.obs;
  final Rxn<ProfileModel> profile = Rxn<ProfileModel>();
  final Rxn<File> avatarFile = Rxn<File>();

  final formKey = GlobalKey<FormState>();
  final RxBool isLoading = true.obs;
  final RxBool isDeleting = false.obs;

  late TextEditingController fullNameController;
  late TextEditingController emailController;
  late TextEditingController phoneController;
  late TextEditingController addressController;
  // Free-text area, used when the selected district has no area list
  late TextEditingController areaController;

  // Service provider fields
  late TextEditingController businessNameController;
  late TextEditingController experienceController;
  late TextEditingController serviceAreaController;

  final RxList<String> categories = <String>[].obs;
  final selectedCategory = RxnString();
  final RxBool isCategoriesLoading = false.obs;
  final Map<String, String> _categoryIdsByName = {};

  // Services picker (technicians): the selected services decide which
  // customer requests reach them, same as the web profile form.
  final RxList<ServiceModel> services = <ServiceModel>[].obs;
  final RxList<String> selectedServiceIds = <String>[].obs;
  final RxString serviceSearch = ''.obs;
  final RxBool showAllServices = false.obs;
  // Never send serviceIds unless the list loaded: saving after a failed
  // load would otherwise wipe the technician's selection.
  bool _servicesLoaded = false;

  bool get isBuyer => profileType.value == ProfileType.buyer;
  bool get isServiceProvider =>
      profileType.value == ProfileType.serviceProvider;

  final _geoRepo = GeoRepository();

  final selectedDistrictId = RxnString();
  final selectedDistrict = RxnString();
  final selectedArea = RxnString();

  final RxList<GeoModel> districtList = <GeoModel>[].obs;
  final RxList<GeoModel> areaList = <GeoModel>[].obs;
  final RxBool isDistrictsLoading = false.obs;
  final RxBool isAreasLoading = false.obs;

  // Keep string list for backward compatibility with dropdowns
  List<String> get districts => districtList.map((d) => d.name).toList();
  List<String> get currentAreas => areaList.map((a) => a.name).toList();

  /// District picked but it has no areas: let the user type one.
  bool get useAreaTextField =>
      selectedDistrict.value != null &&
      !isAreasLoading.value &&
      areaList.isEmpty;

  static String _norm(String? v) => (v ?? '').trim().toLowerCase();

  /// Saved values may be the English or the Bangla name.
  GeoModel? _matchGeo(List<GeoModel> list, String saved) {
    final target = _norm(saved);
    if (target.isEmpty) return null;
    for (final g in list) {
      if (_norm(g.name) == target || _norm(g.nameBn) == target) return g;
    }
    return null;
  }

  List<ServiceModel> get visibleServices {
    final q = _norm(serviceSearch.value);
    final categoryId = _categoryIdsByName[selectedCategory.value ?? ''];
    final byCategory = !showAllServices.value && categoryId != null;
    return services.where((service) {
      if (byCategory &&
          service.categoryId.isNotEmpty &&
          service.categoryId != categoryId) {
        return false;
      }
      if (q.isEmpty) return true;
      return _norm(service.title).contains(q) ||
          _norm(service.titleBn).contains(q);
    }).toList();
  }

  String serviceLabel(ServiceModel service) =>
      LocalizedText.pick(service.title, service.titleBn);

  void toggleService(String id) {
    if (selectedServiceIds.contains(id)) {
      selectedServiceIds.remove(id);
    } else {
      selectedServiceIds.add(id);
    }
  }

  Future<void> fetchServices() async {
    try {
      services.assignAll(await _repository.getServices());
      _servicesLoaded = true;
    } catch (_) {
      // Picker stays empty; the saved selection is left untouched.
    }
  }

  Future<void> fetchDistricts() async {
    isDistrictsLoading.value = true;
    try {
      districtList.assignAll(await _geoRepo.getDistricts());
    } catch (_) {
    } finally {
      if (!isClosed) isDistrictsLoading.value = false;
    }
  }

  Future<void> onDistrictSelected(String districtName) async {
    selectedDistrict.value = districtName;
    selectedArea.value = null;
    areaController.clear();
    areaList.clear();
    final district = districtList.firstWhere(
      (d) => d.name == districtName,
      orElse: () => GeoModel(id: '', name: '', nameBn: ''),
    );
    if (district.id.isEmpty) return;
    selectedDistrictId.value = district.id;
    isAreasLoading.value = true;
    try {
      areaList.assignAll(await _geoRepo.getAreas(district.id));
    } catch (_) {
    } finally {
      if (!isClosed) isAreasLoading.value = false;
    }
  }

  void onAreaSelected(String area) => selectedArea.value = area;

  void onCategorySelected(String category) {
    selectedCategory.value = category;
  }

  @override
  void onInit() {
    super.onInit();

    fullNameController = TextEditingController();
    emailController = TextEditingController();
    phoneController = TextEditingController();
    addressController = TextEditingController();
    areaController = TextEditingController();
    businessNameController = TextEditingController();
    experienceController = TextEditingController();
    serviceAreaController = TextEditingController();

    final args = Get.arguments;
    if (args is ProfileType) profileType.value = args;

    _loadProfileData();
  }

  /// Categories and districts must be loaded before the profile, which
  /// matches its saved category and district against them.
  Future<void> _loadProfileData() async {
    await Future.wait([fetchCategories(), fetchDistricts(), fetchServices()]);
    if (isClosed) return;
    await fetchMyProfile();
  }

  Future<void> fetchCategories() async {
    try {
      isCategoriesLoading.value = true;
      final idsByName = await _repository.getCategoryIdsByName();
      _categoryIdsByName
        ..clear()
        ..addAll(idsByName);
      categories.assignAll(idsByName.keys);
    } catch (_) {
      // Category list is optional; the profile still loads without it.
    } finally {
      isCategoriesLoading.value = false;
    }
  }

  Future<void> fetchMyProfile() async {
    try {
      isLoading.value = true;

      final p = await _repository.getMyProfile();
      profile.value = p;

      // Cache avatar for use in comments/replies
      if (p.avatar.isNotEmpty) {
        Get.find<LocalStorageService>().write('user_avatar', p.avatar);
      }

      // Account type comes from the server (roleModelName)
      profileType.value = p.isServiceProvider
          ? ProfileType.serviceProvider
          : ProfileType.buyer;

      fullNameController.text = p.fullName;
      emailController.text = p.email;
      phoneController.text = p.phone;
      addressController.text = p.address;
      businessNameController.text = p.businessName;
      final savedCategory = p.category.trim();
      final matchingCategories = categories.where(
        (category) => category.toLowerCase() == savedCategory.toLowerCase(),
      );
      selectedCategory.value = matchingCategories.isEmpty
          ? null
          : matchingCategories.first;
      experienceController.text = p.experience;
      serviceAreaController.text = p.serviceArea;
      final savedServiceIds = p.serviceIds;
      selectedServiceIds.assignAll(savedServiceIds);
      // Picker opens on "All" when a saved service sits outside the category
      final categoryId = _categoryIdsByName[selectedCategory.value ?? ''];
      showAllServices.value =
          categoryId == null ||
          services.any(
            (s) =>
                savedServiceIds.contains(s.id) &&
                s.categoryId.isNotEmpty &&
                s.categoryId != categoryId,
          );

      areaList.clear();
      if (p.district.isNotEmpty) {
        // Load areas for the saved district (stored in English or Bangla)
        final match = _matchGeo(districtList, p.district);
        selectedDistrict.value = match?.name ?? p.district;
        if (match != null) {
          selectedDistrictId.value = match.id;
          try {
            areaList.assignAll(await _geoRepo.getAreas(match.id));
          } catch (_) {}
        }
      }
      final areaMatch = _matchGeo(areaList, p.area);
      selectedArea.value =
          areaMatch?.name ?? (p.area.isNotEmpty ? p.area : null);
      areaController.text = p.area;
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// Schedules deletion (API signs the account out and drops its push
  /// tokens), then clears the local session.
  Future<void> deleteMyAccount() async {
    final confirmed = await AppServices.showConfirm(
      title: TKeys.deleteAccount.tr,
      message: TKeys.deleteAccountConfirm.tr,
      confirmText: TKeys.deleteAccount.tr,
      cancelText: TKeys.cancel.tr,
    );
    if (confirmed != true) return;

    try {
      isDeleting.value = true;
      await _repository.deleteMyAccount();
      await AppServices.clearSession(unregisterPush: false);
      Get.offAllNamed(AppRoutes.login);
      AppServices.showSuccess(TKeys.deleteAccountScheduled.tr);
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      isDeleting.value = false;
    }
  }

  /// Camera or files, chosen in a bottom sheet. Smaller than other images:
  /// the server caps profile photos at 2 MB.
  Future<void> pickAvatar() async {
    final picked = await AppImagePicker.pickOne(quality: 80, maxSide: 1024);
    if (picked != null) {
      avatarFile.value = picked;
    }
  }

  Future<void> updateProfile() async {
    if (!formKey.currentState!.validate()) return;

    if (selectedDistrict.value == null) {
      AppServices.showWarning(
        TKeys.selectDistrictWarning.tr,
        title: TKeys.missingInfo.tr,
      );
      return;
    }

    if (isServiceProvider && selectedCategory.value == null) {
      AppServices.showWarning(
        TKeys.selectServiceCategoryWarning.tr,
        title: TKeys.missingInfo.tr,
      );
      return;
    }

    try {
      isLoading.value = true;

      final fields = <String, dynamic>{
        'fullName': fullNameController.text.trim(),
        'phone': phoneController.text.trim(),
        'address': addressController.text.trim(),
        'district': selectedDistrict.value,
        'area': useAreaTextField
            ? areaController.text.trim()
            : selectedArea.value,
        if (isServiceProvider) ...{
          'businessName': businessNameController.text.trim(),
          'category': selectedCategory.value,
          'experience': experienceController.text.trim(),
          'serviceArea': serviceAreaController.text.trim(),
          if (_servicesLoaded)
            'serviceIds': jsonEncode(selectedServiceIds.toList()),
        },
      };

      await _repository.updateProfile(fields: fields, avatar: avatarFile.value);

      AppServices.showSuccess('Profile updated successfully');

      await fetchMyProfile(); // refresh with saved values
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    fullNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    areaController.dispose();
    businessNameController.dispose();
    experienceController.dispose();
    serviceAreaController.dispose();
    super.onClose();
  }
}
