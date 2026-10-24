import 'package:kaj_ache/core/error/api_error.dart';
import 'package:kaj_ache/core/utils/app_services.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../profile/models/profile_model.dart';
import '../../profile/repository/profile_repository.dart';
import '../model/portfolio_model.dart';
import '../repository/portfolio_repository.dart';

class PortfolioController extends GetxController {
  final PortfolioRepository _repository;
  final ProfileRepository _profileRepository;
  final ImagePicker _imagePicker;

  PortfolioController({
    PortfolioRepository? repository,
    ProfileRepository? profileRepository,
    ImagePicker? imagePicker,
  })  : _repository = repository ?? PortfolioRepository(),
        _profileRepository = profileRepository ?? ProfileRepository(),
        _imagePicker = imagePicker ?? ImagePicker();

  final portfolioItems = <PortfolioItem>[].obs;
  final profile = Rxn<ProfileModel>();
  final selectedImage = Rxn<File>();

  final isLoading = false.obs;
  final isSaving = false.obs;
  final deletingId = ''.obs;
  final errorMessage = ''.obs;

  final formKey = GlobalKey<FormState>();
  final serviceDetailsController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    loadPortfolio();
  }

  Future<void> loadPortfolio() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final currentProfile = await _profileRepository.getMyProfile();
      // Ask the server for this technician's items only instead of
      // downloading every portfolio and filtering here.
      final portfolios =
          await _repository.getPortfolios(technitianId: currentProfile.id);

      profile.value = currentProfile;
      portfolioItems.assignAll(
        portfolios.where(
          (item) => item.technitianId == currentProfile.id,
        ),
      );
    } catch (error) {
      errorMessage.value = _cleanError(error);
    } finally {
      isLoading.value = false;
    }
  }

  void prepareCreate() {
    serviceDetailsController.clear();
    selectedImage.value = null;
  }

  void prepareEdit(PortfolioItem item) {
    serviceDetailsController.text = item.servicedetails;
    selectedImage.value = null;
  }

  Future<void> pickImage() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1600,
    );

    if (picked != null) {
      selectedImage.value = File(picked.path);
    }
  }

  Future<bool> createPortfolio() async {
    if (!(formKey.currentState?.validate() ?? false)) return false;

    final currentProfile = profile.value;
    if (currentProfile == null || currentProfile.id.isEmpty) {
      AppServices.showWarning(
        'Technician profile information is missing.',
        title: 'Unable to save',
      );
      return false;
    }

    final image = selectedImage.value;
    if (image == null) {
      AppServices.showWarning(
        'Please select a portfolio image.',
        title: 'Image required',
      );
      return false;
    }

    try {
      isSaving.value = true;
      final item = await _repository.createPortfolio(
        technitianId: currentProfile.id,
        technitianName: currentProfile.fullName,
        image: image,
        servicedetails: serviceDetailsController.text.trim(),
      );
      portfolioItems.insert(0, item);
      AppServices.showSuccess('Portfolio work added successfully.');
      return true;
    } catch (error) {
      AppServices.showError(_cleanError(error));
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> updatePortfolio(PortfolioItem original) async {
    if (!(formKey.currentState?.validate() ?? false)) return false;

    final currentProfile = profile.value;
    if (currentProfile == null || currentProfile.id.isEmpty) {
      AppServices.showWarning(
        'Technician profile information is missing.',
        title: 'Unable to save',
      );
      return false;
    }

    try {
      isSaving.value = true;
      final updated = await _repository.updatePortfolio(
        portfolio: original,
        technitianId: currentProfile.id,
        technitianName: currentProfile.fullName,
        servicedetails: serviceDetailsController.text.trim(),
        image: selectedImage.value,
      );

      final index = portfolioItems.indexWhere((item) => item.id == original.id);
      if (index >= 0) portfolioItems[index] = updated;

      AppServices.showSuccess('Portfolio work updated successfully.');
      return true;
    } catch (error) {
      AppServices.showError(_cleanError(error));
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deletePortfolio(PortfolioItem item) async {
    try {
      deletingId.value = item.id;
      await _repository.deletePortfolio(item.id);
      portfolioItems.removeWhere((entry) => entry.id == item.id);
      AppServices.showSuccess('Portfolio work deleted successfully.');
    } catch (error) {
      AppServices.showError(_cleanError(error));
    } finally {
      deletingId.value = '';
    }
  }

  String _cleanError(Object error) {
    return apiErrorMessage(error);
  }

  @override
  void onClose() {
    serviceDetailsController.dispose();
    super.onClose();
  }
}
