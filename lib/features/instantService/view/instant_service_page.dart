import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:html_editor_enhanced/html_editor.dart';

import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../controller/instant_service_controller.dart';

/// Create/post form for an Instant Service — a customer posts an ad-hoc job
/// request, technicians bid on it, the customer selects a bidder and only
/// THEN pays the platform fee (see `InstantServiceController`).
class InstantServicePage extends GetView<InstantServiceController> {
  const InstantServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: CommonAppBar(
        title: TKeys.postInstantService.tr,
        showLanguageToggle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.bolt_outlined, color: colorScheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      TKeys.instantServiceIntro.tr,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              Text(TKeys.coverImage.tr,
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Obx(
                () => _CoverImagePicker(
                  image: controller.pickedImage.value,
                  onTap: controller.pickCoverImage,
                ),
              ),

              const SizedBox(height: 18),

              Text(TKeys.instantServiceTitleLabel.tr,
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: controller.titleController,
                maxLength: InstantServiceController.titleMaxLength,
                validator: (v) => v == null || v.trim().isEmpty
                    ? TKeys.titleRequired.tr
                    : null,
                decoration: InputDecoration(
                  hintText: TKeys.instantServiceTitleHint.tr,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),

              const SizedBox(height: 10),

              Text('${TKeys.category.tr} ${TKeys.optionalSuffix.tr}',
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Obx(
                () => DropdownButtonFormField<String>(
                  initialValue: controller.selectedCategoryId.value,
                  isExpanded: true,
                  hint: Text(TKeys.selectCategory.tr, maxLines: 1, overflow: TextOverflow.ellipsis),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.category_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: [
                    DropdownMenuItem<String>(value: null, child: Text(TKeys.noCategory.tr)),
                    ...controller.categories.map(
                      (category) => DropdownMenuItem<String>(
                        value: category.id,
                        child: Text(category.localizedName, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (value) => controller.selectedCategoryId.value = value,
                ),
              ),

              const SizedBox(height: 18),

              Text(TKeys.problemDetails.tr,
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: HtmlEditor(
                    controller: controller.detailsEditorController,
                    htmlEditorOptions: HtmlEditorOptions(
                      hint: TKeys.problemDetailsHint.tr,
                      shouldEnsureVisible: true,
                    ),
                    htmlToolbarOptions: const HtmlToolbarOptions(
                      defaultToolbarButtons: [
                        FontButtons(
                          bold: true,
                          italic: true,
                          underline: true,
                          clearAll: false,
                          strikethrough: false,
                          superscript: false,
                          subscript: false,
                        ),
                        ListButtons(listStyles: false),
                      ],
                    ),
                    otherOptions: const OtherOptions(height: 260),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: controller.priceMinController,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n <= 0) return TKeys.enterPrice.tr;
                        if (n > InstantServiceController.maxAmount) return TKeys.amountTooLarge.tr;
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: TKeys.priceMin.tr,
                        hintText: TKeys.priceRangeHint.tr,
                        prefixText: '৳ ',
                        prefixIcon: const Icon(Icons.arrow_downward_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: controller.priceMaxController,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n <= 0) return TKeys.enterPrice.tr;
                        if (n > InstantServiceController.maxAmount) return TKeys.amountTooLarge.tr;
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: TKeys.priceMax.tr,
                        hintText: TKeys.priceRangeHint.tr,
                        prefixText: '৳ ',
                        prefixIcon: const Icon(Icons.arrow_upward_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              TextFormField(
                controller: controller.addressController,
                maxLength: InstantServiceController.addressMaxLength,
                validator: (v) => v == null || v.trim().isEmpty
                    ? TKeys.addressRequired.tr
                    : null,
                decoration: InputDecoration(
                  labelText: TKeys.serviceAddress.tr,
                  hintText: TKeys.addressHint.tr,
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),

              const SizedBox(height: 14),

              Obx(() {
                final names = controller.districts.map((d) => d.name).toList();
                final selected = controller.selectedDistrict.value;
                final isBangla = Get.locale?.languageCode == 'bn';
                return DropdownButtonFormField<String>(
                  initialValue: names.contains(selected) ? selected : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${TKeys.district.tr} ${TKeys.optionalSuffix.tr}',
                    prefixIcon: const Icon(Icons.map_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: controller.districts
                      .map((d) => DropdownMenuItem<String>(
                            value: d.name,
                            child: Text(d.localizedName(isBangla)),
                          ))
                      .toList(),
                  onChanged: (value) => controller.selectedDistrict.value = value,
                );
              }),

              const SizedBox(height: 18),

              Text('${TKeys.scheduleLabel.tr} ${TKeys.optionalSuffix.tr}',
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: GetBuilder<InstantServiceController>(
                      builder: (_) => TextFormField(
                        controller: controller.dateController,
                        readOnly: true,
                        onTap: () => controller.pickDate(context),
                        decoration: InputDecoration(
                          labelText: TKeys.dateLabel.tr,
                          hintText: TKeys.pickDate.tr,
                          prefixIcon: const Icon(Icons.calendar_today_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Obx(
                      () => DropdownButtonFormField<String>(
                        value: controller.selectedTime.value,
                        isExpanded: true,
                        hint: Text(TKeys.pickTime.tr, maxLines: 1, overflow: TextOverflow.ellipsis),
                        decoration: InputDecoration(
                          labelText: TKeys.timeSlot.tr,
                          prefixIcon: const Icon(Icons.access_time_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        items: controller.timeSlots
                            .map((time) => DropdownMenuItem<String>(value: time, child: Text(time, maxLines: 1, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (value) => controller.selectedTime.value = value,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              Obx(
                () => SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.isLoading.value
                        ? null
                        : controller.submitInstantService,
                    icon: controller.isLoading.value
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.bolt_outlined, size: 18),
                    label: Text(
                      controller.isLoading.value
                          ? TKeys.loading.tr
                          : TKeys.postInstantService.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tappable cover-photo picker box shown above the title field. Shows a
/// dashed-look placeholder with an icon when no image has been picked yet,
/// otherwise previews the picked file.
class _CoverImagePicker extends StatelessWidget {
  final File? image;
  final VoidCallback onTap;

  const _CoverImagePicker({required this.image, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 160,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: image != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(image!, fit: BoxFit.cover),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: colorScheme.surface.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.edit_outlined, size: 16),
                          const SizedBox(width: 6),
                          Text(TKeys.change.tr),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 40,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(TKeys.tapToSelectImage.tr),
                ],
              ),
      ),
    );
  }
}
