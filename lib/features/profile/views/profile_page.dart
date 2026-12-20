import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../verification/verification_page.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/shimmers/profile_shimmer.dart';
import '../../advertisements/widget/ad_banner.dart';
import '../controllers/profile_controller.dart';
import 'edit_profile_page.dart';
import 'package:kaj_ache/shared/widgets/app_network_image.dart';

class MyProfilePage extends GetView<ProfileController> {
  const MyProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: const CommonAppBar(
        title: 'my_profile',
        showBack: false,
        showLanguageToggle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.profile.value == null) {
          return const ProfileShimmer();
        }

        final avatar = controller.profile.value?.avatar ?? '';

        return RefreshIndicator(
          onRefresh: controller.fetchMyProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.of(context).padding.bottom,
            ),
            // Tablets / landscape: keep the cards at a readable width
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: profileMaxWidth),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 42,
                            backgroundColor: colorScheme.primary.withOpacity(
                              0.12,
                            ),
                            backgroundImage: avatar.isNotEmpty
                                ? appNetworkImageProvider(avatar)
                                : null,
                            child: avatar.isEmpty
                                ? Icon(
                                    Icons.person,
                                    size: 42,
                                    color: colorScheme.primary,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            controller.isBuyer
                                ? controller.fullNameController.text
                                : (controller
                                          .businessNameController
                                          .text
                                          .isNotEmpty
                                      ? controller.businessNameController.text
                                      : controller.fullNameController.text),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            controller.isBuyer
                                ? TKeys.buyerAccount.tr
                                : TKeys.serviceProvider.tr,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                Get.to(
                                  () => const EditProfilePage(),
                                  arguments: controller.profileType.value,
                                );
                              },
                              icon: const Icon(Icons.edit_outlined),
                              label: Text(TKeys.editProfile.tr),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AdBanner(
                      position: 'profile_middle',
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),

                    const SizedBox(height: 16),
                    _ProfileSection(
                      title: TKeys.basicInformation.tr,
                      children: [
                        _InfoRow(
                          label: TKeys.fullname.tr,
                          value: controller.fullNameController.text,
                        ),
                        _InfoRow(
                          label: TKeys.email.tr,
                          value: controller.emailController.text,
                        ),
                        _InfoRow(
                          label: TKeys.phone.tr,
                          value: controller.phoneController.text,
                        ),
                        _InfoRow(
                          label: TKeys.address.tr,
                          value: controller.addressController.text,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (controller.isBuyer)
                      _ProfileSection(
                        title: TKeys.buyerDetails.tr,
                        children: [
                          _InfoRow(
                            label: TKeys.jobsPosted.tr,
                            value:
                                '${controller.profile.value?.jobPostCount ?? 0}',
                          ),
                          _InfoRow(
                            label: TKeys.totalSpent.tr,
                            value:
                                '৳${controller.profile.value?.totalSpent ?? 0}',
                          ),
                          _InfoRow(
                            label: TKeys.trustScore.tr,
                            value:
                                '${controller.profile.value?.trustScore ?? 0}',
                          ),
                        ],
                      ),
                    if (controller.isServiceProvider)
                      _ProfileSection(
                        title: TKeys.serviceProviderDetails.tr,
                        children: [
                          _InfoRow(
                            label: TKeys.businessName.tr,
                            value: controller.businessNameController.text,
                          ),
                          _InfoRow(
                            label: TKeys.category.tr,
                            value: controller.selectedCategory.value ?? '',
                          ),
                          _InfoRow(
                            label: TKeys.experience.tr,
                            value: controller.experienceController.text,
                          ),
                          _InfoRow(
                            label: TKeys.serviceArea.tr,
                            value: controller.serviceAreaController.text,
                          ),
                          _InfoRow(
                            label: TKeys.rating.tr,
                            value: '${controller.profile.value?.rating ?? 0}',
                          ),
                          _InfoRow(
                            label: TKeys.completedJobs.tr,
                            value:
                                '${controller.profile.value?.totalJobsCompleted ?? 0}',
                          ),
                        ],
                      ),
                    if (controller.isServiceProvider) ...[
                      const SizedBox(height: 16),
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: colorScheme.outlineVariant),
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.verified_user_outlined,
                            color: colorScheme.primary,
                          ),
                          title: Text(TKeys.verifyAndPlan.tr),
                          subtitle: Text(TKeys.verifyAndPlanSubtitle.tr),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Get.to(() => const VerificationPage()),
                        ),
                      ),
                    ],
                    // Change password (web: Profile > Security)
                    const SizedBox(height: 16),
                    Card(
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: ListTile(
                        leading: Icon(
                          Icons.lock_reset_outlined,
                          color: colorScheme.primary,
                        ),
                        title: Text(TKeys.changePassword.tr),
                        subtitle: Text(TKeys.changePasswordSubtitle.tr),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Get.toNamed(AppRoutes.changePassword),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: controller.isDeleting.value
                            ? null
                            : controller.deleteMyAccount,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.error,
                          side: BorderSide(color: colorScheme.error),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: controller.isDeleting.value
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colorScheme.error,
                                ),
                              )
                            : const Icon(Icons.delete_forever_outlined),
                        label: Text(TKeys.deleteAccount.tr),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

const double profileMaxWidth = 600;

class _ProfileSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _ProfileSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Proportional instead of a fixed 130px, so long (Bangla) labels and
          // large text sizes don't crush the value on narrow phones
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
