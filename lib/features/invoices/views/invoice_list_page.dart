import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/shimmers/shimmer_helpers.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/widgets/error_widget.dart';
import '../controllers/invoice_list_controller.dart';
import '../models/invoice_model.dart';
import '../widgets/invoice_format.dart';

class InvoiceListPage extends GetView<InvoiceListController> {
  const InvoiceListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: CommonAppBar(
        title: TKeys.invoices.tr,
        showLanguageToggle: true,
      ),
      body: Column(
        children: [
          const _InvoiceFilters(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildList() {
    return Obx(() {
        if (controller.isLoading.value && controller.invoices.isEmpty) {
          return const _InvoiceListShimmer();
        }

        final error = controller.errorMessage.value;
        if (error != null && controller.invoices.isEmpty) {
          return _ScrollableMessage(
            onRefresh: controller.fetchInvoices,
            child: AppErrorWidget(
              type: ErrorType.general,
              title: TKeys.invoiceLoadFailed.tr,
              message: error,
              actionLabel: TKeys.retry.tr,
              onAction: controller.fetchInvoices,
            ),
          );
        }

        if (controller.invoices.isEmpty) {
          return _ScrollableMessage(
            onRefresh: controller.fetchInvoices,
            child: _EmptyInvoices(filtered: controller.isFiltered),
          );
        }

        final count = controller.invoices.length;
        return RefreshIndicator(
          onRefresh: controller.fetchInvoices,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 300 &&
                  !controller.loadMoreError.value) {
                controller.loadMore();
              }
              return false;
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: count + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == count) return const _ListFooter();
                final invoice = controller.invoices[index];
                return _InvoiceCard(
                  invoice: invoice,
                  onTap: () => Get.toNamed(
                    AppRoutes.invoiceDetails,
                    arguments: invoice,
                  ),
                );
              },
            ),
          ),
        );
      });
  }
}

/// Type + status dropdowns (web: InvoicesView filters).
class _InvoiceFilters extends GetView<InvoiceListController> {
  const _InvoiceFilters();

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label) => InputDecoration(
          labelText: label,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        );

    return Obx(() {
      final type = controller.filterType.value;
      final status = controller.filterStatus.value;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('type-$type'),
                    initialValue: type,
                    isExpanded: true,
                    decoration: deco(TKeys.invoiceType.tr),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(TKeys.invoiceAllTypes.tr),
                      ),
                      for (final t in InvoiceListController.types)
                        DropdownMenuItem(
                          value: t,
                          child: Text(
                            InvoiceFormat.typeLabel(t),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => controller.setFilters(type: v ?? ''),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('status-$status'),
                    initialValue: status,
                    isExpanded: true,
                    decoration: deco(TKeys.invoiceStatusLabel.tr),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(TKeys.invoiceAllStatuses.tr),
                      ),
                      for (final st in InvoiceListController.statuses)
                        DropdownMenuItem(
                          value: st,
                          child: Text(
                            InvoiceFormat.status(st).label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => controller.setFilters(status: v ?? ''),
                  ),
                ),
              ],
            ),
            if (controller.isFiltered)
              TextButton.icon(
                onPressed: controller.clearFilters,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: Text(TKeys.invoiceClearFilters.tr),
              ),
          ],
        ),
      );
    });
  }
}

class _ListFooter extends GetView<InvoiceListController> {
  const _ListFooter();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingMore.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        );
      }
      if (controller.hasMore.value) {
        // Shown when the automatic load failed or the list is too short to
        // scroll; tapping retries the next page.
        return Center(
          child: TextButton.icon(
            onPressed: controller.loadMore,
            icon: const Icon(Icons.expand_more_rounded),
            label: Text(TKeys.invoiceLoadMore.tr),
          ),
        );
      }
      return const SizedBox.shrink();
    });
  }
}

class _InvoiceCard extends StatelessWidget {
  final InvoiceModel invoice;
  final VoidCallback onTap;

  const _InvoiceCard({required this.invoice, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surface,
      elevation: 2,
      shadowColor: colorScheme.shadow.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  InvoiceFormat.typeIcon(invoice.paymentType),
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      InvoiceFormat.digits(invoice.invoiceNumber),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      InvoiceFormat.typeLabel(invoice.paymentType),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            InvoiceFormat.date(invoice.date),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    InvoiceFormat.money(invoice.total),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 130),
                    child: InvoiceStatusChip(status: invoice.status),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScrollableMessage extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const _ScrollableMessage({required this.onRefresh, required this.child});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _EmptyInvoices extends StatelessWidget {
  final bool filtered;

  const _EmptyInvoices({this.filtered = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            filtered ? TKeys.invoiceNoMatches.tr : TKeys.invoiceNoInvoices.tr,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            filtered
                ? TKeys.invoiceNoMatchesMsg.tr
                : TKeys.invoiceNoInvoicesMsg.tr,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceListShimmer extends StatelessWidget {
  const _InvoiceListShimmer();

  @override
  Widget build(BuildContext context) {
    return buildShimmer(
      context,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: 7,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => const Row(
          children: [
            ShimmerBox(width: 46, height: 46, radius: 14),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 150, height: 14),
                  SizedBox(height: 8),
                  ShimmerBox(width: 110, height: 11),
                  SizedBox(height: 8),
                  ShimmerBox(width: 90, height: 11),
                ],
              ),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ShimmerBox(width: 70, height: 16),
                SizedBox(height: 10),
                ShimmerBox(width: 56, height: 20, radius: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
