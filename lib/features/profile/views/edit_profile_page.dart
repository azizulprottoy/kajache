import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/widgets/custom_text_field.dart';
import '../../../shared/widgets/serachable_dropdown_field.dart';
import '../../auth/utils/bd_phone.dart';
import '../controllers/profile_controller.dart';
import 'package:kaj_ache/shared/widgets/app_network_image.dart';
import 'profile_page.dart' show profileMaxWidth;

class EditProfilePage extends GetView<ProfileController> {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: const CommonAppBar(
        title: 'edit_profile',
        showBack: false,
        showLanguageToggle: true,
      ),
      body: Obx(
        () => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(context).padding.bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: profileMaxWidth),
              child: Form(
                key: controller.formKey,
                child: Column(
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: controller.pickAvatar,
                        child: Stack(
                          children: [
                            Builder(
                              builder: (_) {
                                final file = controller.avatarFile.value;
                                final url =
                                    controller.profile.value?.avatar ?? '';
                                ImageProvider? img;
                                if (file != null) {
                                  img = FileImage(file);
                                } else if (url.isNotEmpty) {
                                  img = appNetworkImageProvider(url);
                                }
                                return CircleAvatar(
                                  radius: 46,
                                  backgroundColor: colorScheme.primary
                                      .withOpacity(0.12),
                                  backgroundImage: img,
                                  child: img == null
                                      ? Icon(
                                          Icons.person,
                                          size: 46,
                                          color: colorScheme.primary,
                                        )
                                      : null,
                                );
                              },
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: colorScheme.primary,
                                child: const Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    ProfileField(
                      controller: controller.fullNameController,
                      label: TKeys.fullname.tr,
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 14),
                    ProfileField(
                      controller: controller.emailController,
                      label: TKeys.email.tr,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),
                    // Same Bangladesh mobile rule as registration (web + API)
                    TextFormField(
                      controller: controller.phoneController,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return TKeys.phoneRequired.tr;
                        }
                        if (!BdPhone.isValid(value)) {
                          return TKeys.invalidBdPhone.tr;
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: TKeys.phone.tr,
                        prefixIcon: const Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SearchableDropdownField(
                      label: TKeys.district.tr,
                      icon: Icons.map_outlined,
                      value: controller.selectedDistrict.value,
                      items: controller.districts,
                      hint: TKeys.selectDistrict.tr,
                      onSelected: controller.onDistrictSelected,
                    ),
                    const SizedBox(height: 14),
                    if (controller.useAreaTextField)
                      ProfileField(
                        controller: controller.areaController,
                        label: TKeys.area.tr,
                        icon: Icons.location_city_outlined,
                      )
                    else
                      SearchableDropdownField(
                        label: TKeys.area.tr,
                        icon: Icons.location_city_outlined,
                        value: controller.selectedArea.value,
                        items: controller.currentAreas,
                        enabled: controller.selectedDistrict.value != null,
                        hint: controller.selectedDistrict.value == null
                            ? TKeys.selectDistrictFirst.tr
                            : TKeys.selectArea.tr,
                        onSelected: controller.onAreaSelected,
                      ),
                    const SizedBox(height: 14),
                    ProfileField(
                      controller: controller.addressController,
                      label: TKeys.address.tr,
                      icon: Icons.location_on_outlined,
                    ),
                    if (controller.isServiceProvider) ...[
                      const SizedBox(height: 14),
                      ProfileField(
                        controller: controller.businessNameController,
                        label: TKeys.businessName.tr,
                        icon: Icons.business_outlined,
                      ),
                      const SizedBox(height: 14),
                      SearchableDropdownField(
                        label: TKeys.serviceCategory.tr,
                        icon: Icons.miscellaneous_services_outlined,
                        value: controller.selectedCategory.value,
                        items: controller.categories,
                        enabled:
                            !controller.isCategoriesLoading.value &&
                            controller.categories.isNotEmpty,
                        hint: controller.isCategoriesLoading.value
                            ? TKeys.loading.tr
                            : TKeys.serviceCategory.tr,
                        onSelected: controller.onCategorySelected,
                      ),
                      const SizedBox(height: 14),
                      const _ServicesPicker(),
                      const SizedBox(height: 14),
                      ProfileField(
                        controller: controller.experienceController,
                        label: TKeys.experience.tr,
                        icon: Icons.workspace_premium_outlined,
                      ),
                      const SizedBox(height: 14),
                      ProfileField(
                        controller: controller.serviceAreaController,
                        label: TKeys.serviceArea.tr,
                        icon: Icons.map_outlined,
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: controller.isLoading.value
                            ? null
                            : controller.updateProfile,
                        child: controller.isLoading.value
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(TKeys.saveChanges.tr),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Services the technician provides: searchable chips, narrowed to the
/// chosen category unless "All" is picked. Mirrors the web profile form.
class _ServicesPicker extends GetView<ProfileController> {
  const _ServicesPicker();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Obx(() {
      final visible = controller.visibleServices;
      final selected = controller.selectedServiceIds;
      final hasCategory = controller.selectedCategory.value != null;

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withOpacity(0.35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TKeys.servicesYouProvide.tr,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        TKeys.servicesYouProvideHint.tr,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    TKeys.servicesSelectedCount.trParams({
                      'count': '${selected.length}',
                    }),
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => controller.serviceSearch.value = v,
              decoration: InputDecoration(
                isDense: true,
                hintText: TKeys.searchServices.tr,
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (hasCategory) ...[
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(TKeys.myCategoryServices.tr),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(TKeys.allServicesScope.tr),
                  ),
                ],
                selected: {controller.showAllServices.value},
                onSelectionChanged: (v) =>
                    controller.showAllServices.value = v.first,
              ),
            ],
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: visible.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        TKeys.noMatchingServices.tr,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: visible.map((service) {
                          final isSelected = selected.contains(service.id);
                          return FilterChip(
                            label: Text(controller.serviceLabel(service)),
                            selected: isSelected,
                            onSelected: (_) =>
                                controller.toggleService(service.id),
                          );
                        }).toList(),
                      ),
                    ),
            ),
          ],
        ),
      );
    });
  }
}
