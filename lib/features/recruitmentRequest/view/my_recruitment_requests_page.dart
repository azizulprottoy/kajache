import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/utils/media_url_helper.dart';
import '../../../core/utils/html_text.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/booking_status_helper.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../controller/my_recruitment_requests_controller.dart';
import 'package:kaj_ache/shared/widgets/app_network_image.dart';
import 'package:kaj_ache/shared/widgets/default_post_image.dart';

class MyRecruitmentRequestsPage extends GetView<MyRecruitmentRequestsController> {
  const MyRecruitmentRequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: CommonAppBar(
        title: TKeys.myRecruitmentRequests.tr,
        showBack: false,
        showLanguageToggle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.recruitmentRequestPage),
        icon: const Icon(Icons.add),
        label: Text(TKeys.postRecruitmentRequest.tr),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.requests.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.requests.isEmpty) {
          return RefreshIndicator(
            onRefresh: controller.fetchRequests,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.sizeOf(context).height * 0.3),
                Icon(Icons.badge_outlined, size: 64, color: colorScheme.outline),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    TKeys.noJobPostsFound.tr,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchRequests,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount:
                controller.requests.length + (controller.hasMore ? 1 : 0),
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              if (index >= controller.requests.length) {
                return _LoadMoreFooter(
                  isLoading: controller.isLoadingMore,
                  onPressed: controller.loadMore,
                );
              }
              final item = controller.requests[index];
              final statusInfo = BookingStatusHelper.of(item.status);

              return Material(
                color: colorScheme.surface,
                elevation: 2,
                shadowColor: colorScheme.shadow.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () async {
                    await Get.toNamed(
                      AppRoutes.myRecruitmentRequestDetails,
                      arguments: item.id,
                    );
                    // Hire / end / cancel on the details page changes the status
                    controller.fetchRequests();
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: statusInfo.color,
                            borderRadius:
                                const BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: () {
                                      final img = MediaUrlHelper.resolve(item.image);
                                      return img.isNotEmpty
                                          ? AppNetworkImage(
                                              img,
                                              width: 46,
                                              height: 46,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => const DefaultPostImage(width: 46, height: 46),
                                            )
                                          : const DefaultPostImage(width: 46, height: 46);
                                    }(),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title.isEmpty ? TKeys.jobPost.tr : item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          item.duration.isEmpty
                                              ? TKeys.durationNotSpecified.tr
                                              : item.duration,
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: statusInfo.color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    child: Text(
                                      statusInfo.label,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: statusInfo.color,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              if (item.details.trim().isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text(
                                  htmlToPlainText(item.details),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    height: 1.45,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],

                              const SizedBox(height: 16),
                              Divider(height: 1, color: colorScheme.outlineVariant),
                              const SizedBox(height: 14),

                              Row(
                                children: [
                                  Expanded(
                                    child: _SummaryItem(
                                      label: TKeys.salaryLabel.tr,
                                      value: item.salaryLabel,
                                      icon: Icons.payments_outlined,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 38,
                                    color: colorScheme.outlineVariant,
                                  ),
                                  Expanded(
                                    child: _SummaryItem(
                                      label: TKeys.applicantsLabel.tr,
                                      value: '${item.bidsCount}',
                                      icon: Icons.people_alt_outlined,
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Load more" footer for paged lists.
class _LoadMoreFooter extends StatelessWidget {
  final RxBool isLoading;
  final VoidCallback onPressed;

  const _LoadMoreFooter({required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Center(
        child: Obx(() => isLoading.value
            ? const Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : OutlinedButton.icon(
                onPressed: onPressed,
                icon: const Icon(Icons.expand_more_rounded),
                label: Text(TKeys.loadMore.tr),
              )),
      ),
    );
  }
}
