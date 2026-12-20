import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/translation_keys.dart';
import '../../shared/widgets/common_app_bar.dart';
import 'verification_controller.dart';
import 'verification_models.dart';

/// Technician subscription + verification documents (web: profile
/// "Verify & Plan" tab). Bidding needs both.
class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(VerificationController());
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: CommonAppBar(
        title: TKeys.verifyAndPlan.tr,
        showBack: true,
        showLanguageToggle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value &&
            controller.subscription.value == null &&
            controller.requirements.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: controller.loadAll,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + MediaQuery.of(context).padding.bottom,
            ),
            children: [
              _SubscriptionSection(controller: controller),
              const SizedBox(height: 20),
              _VerificationSection(controller: controller),
            ],
          ),
        );
      }),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool good;

  const _StatusChip({required this.label, required this.good});

  @override
  Widget build(BuildContext context) {
    final color = good ? Colors.green.shade700 : Colors.orange.shade800;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

class _SubscriptionSection extends StatelessWidget {
  final VerificationController controller;

  const _SubscriptionSection({required this.controller});

  String _date(DateTime? d) => d == null
      ? ''
      : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Obx(() {
      final sub = controller.subscription.value;
      final active = sub?.isActive ?? false;

      return _Card(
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
                        TKeys.monthlySubscription.tr,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        active
                            ? TKeys.subscriptionActiveTitle.trParams({
                                'name': sub!.planName,
                              })
                            : TKeys.subscriptionRequiredTitle.tr,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        active
                            ? TKeys.subscriptionActiveInfo.trParams({
                                'days': '${sub!.daysRemaining}',
                                'date': _date(sub.endDate),
                              })
                            : TKeys.subscriptionInactiveInfo.tr,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusChip(label: sub?.status ?? 'none', good: active),
              ],
            ),
            if (sub == null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: controller.loadAll,
                icon: const Icon(Icons.refresh),
                label: Text(TKeys.retry.tr),
              ),
            ],
            for (final plan in sub?.plans ?? const <SubscriptionPlan>[]) ...[
              const SizedBox(height: 12),
              _PlanTile(controller: controller, plan: plan, extend: active),
            ],
          ],
        ),
      );
    });
  }
}

class _PlanTile extends StatelessWidget {
  final VerificationController controller;
  final SubscriptionPlan plan;
  final bool extend;

  const _PlanTile({
    required this.controller,
    required this.plan,
    required this.extend,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '৳${plan.price}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    TKeys.planDays.trParams({'days': '${plan.durationDays}'}),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (plan.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(plan.description, style: theme.textTheme.bodySmall),
          ],
          for (final feature in plan.features)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 14,
                    color: Colors.green.shade600,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(feature, style: theme.textTheme.bodySmall),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Obx(() {
              final busy = controller.subscribingPlanId.value == plan.id;
              return FilledButton(
                onPressed: controller.subscribingPlanId.value.isNotEmpty
                    ? null
                    : () => controller.subscribe(plan),
                child: Text(
                  busy
                      ? TKeys.activating.tr
                      : extend
                      ? TKeys.extendPlan.trParams({
                          'days': '${plan.durationDays}',
                          'price': '${plan.price}',
                        })
                      : TKeys.activatePlan.trParams({'price': '${plan.price}'}),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _VerificationSection extends StatelessWidget {
  final VerificationController controller;

  const _VerificationSection({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Obx(() {
      final status = controller.subscription.value?.verificationStatus ?? '';
      final verified = status == 'approved';

      return _Card(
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
                        TKeys.verificationDocuments.tr,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        TKeys.submitDocumentsTitle.tr,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        TKeys.verifiedOnlyBidInfo.tr,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusChip(
                  label: status.isEmpty ? 'pending' : status,
                  good: verified,
                ),
              ],
            ),
            if (controller.requirements.isEmpty) ...[
              const SizedBox(height: 12),
              Text(
                TKeys.noDocumentsRequired.tr,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            for (final req in controller.requirements) ...[
              const SizedBox(height: 12),
              _DocumentTile(controller: controller, requirement: req),
            ],
          ],
        ),
      );
    });
  }
}

class _DocumentTile extends StatelessWidget {
  final VerificationController controller;
  final VerificationRequirement requirement;

  const _DocumentTile({required this.controller, required this.requirement});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final code = requirement.code;

    return Obx(() {
      final submitted = controller.submitted[code];
      final front = controller.frontFiles[code];
      final back = controller.backFiles[code];
      final uploading = controller.uploadingCode.value == code;

      Widget fileButton(String label, bool isBack, String? picked) =>
          OutlinedButton.icon(
            onPressed: () => controller.pickFile(code, back: isBack),
            icon: Icon(
              picked == null ? Icons.upload_file : Icons.check,
              size: 18,
            ),
            label: Text(picked ?? label, overflow: TextOverflow.ellipsis),
          );

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        requirement.isRequired
                            ? '${requirement.name} *'
                            : requirement.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (requirement.description.isNotEmpty)
                        Text(
                          requirement.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (submitted != null)
                  _StatusChip(
                    label: submitted.status,
                    good: submitted.status == 'approved',
                  ),
              ],
            ),
            if (submitted != null && submitted.reviewNotes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  TKeys.adminNote.trParams({'note': submitted.reviewNotes}),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextFormField(
              initialValue: controller.docNumbers[code] ?? '',
              onChanged: (v) => controller.docNumbers[code] = v,
              decoration: InputDecoration(
                isDense: true,
                labelText: TKeys.documentNumber.tr,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            fileButton(
              TKeys.frontMainFile.tr,
              false,
              front?.path.split('/').last,
            ),
            if (requirement.requiresBothSides) ...[
              const SizedBox(height: 8),
              fileButton(
                TKeys.backSideFile.tr,
                true,
                back?.path.split('/').last,
              ),
            ],
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: controller.uploadingCode.value.isNotEmpty
                  ? null
                  : () => controller.uploadDocument(requirement),
              icon: uploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.upload),
              label: Text(
                submitted == null
                    ? TKeys.submitDocument.tr
                    : TKeys.resubmitDocument.tr,
              ),
            ),
          ],
        ),
      );
    });
  }
}
