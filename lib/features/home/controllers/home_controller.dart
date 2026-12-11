import 'package:kaj_ache/core/error/api_error.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:kaj_ache/core/utils/app_services.dart';
import '../../../core/auth/auth_session.dart';
import '../../../app/routes/app_routes.dart';
import '../../category_details/arguments/category_details_arguments.dart';
import '../../service_details/arguments/service_details_arguments.dart';
import '../models/banner_response_model.dart';
import '../models/category_response_model.dart';
import '../models/services_response_model.dart';
import '../repository/home_repository.dart';
import '../../main/controller/main_controller.dart';
import '../../services/controllers/all_services_controller.dart';
import '../../instantService/model/instant_service_model.dart';
import '../../instantService/repository/instant_service_repository.dart';
import '../../recruitmentRequest/model/recruitment_request_model.dart';
import '../../recruitmentRequest/repository/recruitment_request_repository.dart';

class HomeController extends GetxController {
  final HomeRepository _homeRepository = Get.find<HomeRepository>();
  final _instantRepo = InstantServiceRepository();
  final _recruitRepo = RecruitmentRequestRepository();

  final RxBool isLoading = false.obs;
  final RxList<InstantServiceModel> instantServices = <InstantServiceModel>[].obs;
  final RxList<RecruitmentRequestModel> recruitmentPosts = <RecruitmentRequestModel>[].obs;
  final RxInt currentIndex = 1.obs;
  final RxInt currentBannerIndex = 0.obs;

  final RxList<AppBannerModel> banners = <AppBannerModel>[].obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  /// Home shows two rows of categories until "See All" expands the grid.
  final RxBool showAllCategories = false.obs;

  void toggleCategories() => showAllCategories.toggle();

  final RxList<ServiceModel> popularServices = <ServiceModel>[].obs;
  final RxList<ServiceModel> vehicleServices = <ServiceModel>[].obs;

  late PageController bannerPageController;
  Timer? _bannerTimer;

  @override
  void onInit() {
    super.onInit();
    bannerPageController = PageController();
    fetchHomeData();
  }

  Future<void> fetchHomeData() async {
    isLoading.value = true;

    if (AuthSession.signedIn.value) _fetchMyActiveLists();

    // Each section loads independently so one failing endpoint doesn't
    // hide the others; only the first error is shown.
    Object? firstError;
    Future<void> guard(Future<void> Function() load) async {
      try {
        await load();
      } catch (e) {
        firstError ??= e;
      }
    }

    await Future.wait([
      guard(fetchBanners),
      guard(fetchCategories),
      guard(fetchPopularServices),
    ]);

    // Needs the categories above; failures just hide the strip.
    unawaited(fetchVehicleServices().catchError((_) {}));

    if (isClosed) return;
    isLoading.value = false;
    final error = firstError;
    if (error != null) {
      AppServices.showError(apiErrorMessage(error), title: 'error'.tr);
    }
  }

  Future<void> fetchBanners() {
    return _homeRepository.getBanners().then((data) {
      banners.assignAll(data);

      if (banners.isNotEmpty) {
        currentBannerIndex.value = 0;
        startBannerAutoSlide();
      }
    });
  }

  Future<void> fetchCategories() {
    return _homeRepository.getCategories().then((data) {
      categories.assignAll(data);
    });
  }

  // The customer's own active instant requests and job posts (/available is
  // technicians only). Failures stay silent, but each loads on its own.
  Future<void> _fetchMyActiveLists() async {
    await Future.wait([
      _instantRepo.getMyInstantServices().then((list) {
        if (!isClosed) {
          instantServices.assignAll(list.where(
            (item) => item.status != 'completed' && item.status != 'cancelled',
          ));
        }
      }).catchError((_) {}),
      _recruitRepo.getMyRecruitmentRequests().then((list) {
        if (!isClosed) {
          recruitmentPosts.assignAll(list.where(
            (item) => item.status != 'ended' && item.status != 'cancelled',
          ));
        }
      }).catchError((_) {}),
    ]);
  }

  // The home page shows a short list; "See all" opens the full one
  static const homeServiceLimit = 8;

  Future<void> fetchPopularServices() {
    return _homeRepository.getServices(limit: homeServiceLimit).then((data) {
      popularServices.assignAll(data);
    });
  }

  // Vehicle rental strip (van, truck, ambulance), same as the website.
  // Hidden until a category with this slug has active services.
  static const vehicleCategorySlug = 'vehicle-rental';
  static const _vehicleOrder = ['van', 'truck', 'ambulance'];

  static int vehicleKindIndex(ServiceModel service) {
    final slug = service.slug.toLowerCase();
    final index = _vehicleOrder.indexWhere(slug.contains);
    return index == -1 ? _vehicleOrder.length : index;
  }

  // Filters the full service list client-side instead of calling
  // /service/category/:slug, which would log a category_viewed event on
  // every home load.
  Future<void> fetchVehicleServices() async {
    final category = categories.firstWhereOrNull((c) => c.slug == vehicleCategorySlug);
    if (category == null) {
      vehicleServices.clear();
      return;
    }
    final all = await _homeRepository.getServices();
    if (isClosed) return;
    final items = all
        .where((s) => s.categoryId == category.id && s.slug.isNotEmpty)
        .toList()
      ..sort((a, b) => vehicleKindIndex(a).compareTo(vehicleKindIndex(b)));
    vehicleServices.assignAll(items);
  }

  void onBannerPageChanged(int index) {
    currentBannerIndex.value = index;
  }

  void startBannerAutoSlide() {
    _bannerTimer?.cancel();

    _bannerTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!bannerPageController.hasClients || banners.isEmpty) return;

      int nextPage = currentBannerIndex.value + 1;

      if (nextPage >= banners.length) {
        nextPage = 0;
      }

      bannerPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  void stopBannerAutoSlide() {
    _bannerTimer?.cancel();
  }

  @override
  void onClose() {
    _bannerTimer?.cancel();
    bannerPageController.dispose();
    super.onClose();
  }

  /// "See all" on Categories / Popular services: switch to the Services tab
  /// (first bottom-nav tab for customers) with the "All services" chip on.
  void openAllServices() {
    if (Get.isRegistered<AllServicesController>()) {
      Get.find<AllServicesController>().selectCategory(null);
    }
    Get.find<MainController>().changeNavIndex(0);
  }

  onCategoryTap(CategoryModel category) {
    Get.toNamed(
      AppRoutes.categoryDetails,
      arguments: CategoryDetailsArgument(categoryId: category.id,categorySlug: category.slug),
    );
  }

  void onServiceTap(ServiceModel service) {
    Get.toNamed(
      AppRoutes.serviceDetails,
      arguments: ServiceDetailsArgument(serviceSlug: service.slug),
    );  }
}