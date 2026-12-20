import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/context_extension.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/widgets/error_widget.dart';
import '../controllers/invoice_details_controller.dart';
import '../models/invoice_model.dart';
import '../widgets/invoice_format.dart';

class InvoiceDetailsPage extends GetView<InvoiceDetailsController> {
  const InvoiceDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: CommonAppBar(
        title: TKeys.invoiceDetails.tr,
        showLanguageToggle: true,
      ),
      body: Obx(() {
        final invoice = controller.invoice.value;

        if (invoice == null) {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          return AppErrorWidget(
            type: ErrorType.notFound,
            title: TKeys.invoiceNotFound.tr,
            message: controller.errorMessage.value ?? '',
            actionLabel: TKeys.retry.tr,
            onAction: controller.fetchInvoice,
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchInvoice,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _HeaderCard(invoice: invoice),
              const SizedBox(height: 14),
              _FileActions(controller: controller),
              const SizedBox(height: 14),
              _DetailsCard(invoice: invoice),
              const SizedBox(height: 14),
              _ItemsCard(invoice: invoice),
              if (invoice.hasRefunds) ...[
                const SizedBox(height: 14),
                _RefundsCard(invoice: invoice),
              ],
            ],
          ),
        );
      }),
    );
  }
}

// ── Building blocks ─────────────────────────────────────────────────────────

/// Download PDF + preview/print, like the web invoice page.
class _FileActions extends StatelessWidget {
  final InvoiceDetailsController controller;

  const _FileActions({required this.controller});

  @override
  Widget build(BuildContext context) {
    Widget spinner() => const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        );

    return Obx(() {
      final downloading = controller.isDownloading.value;
      final previewing = controller.isOpeningPreview.value;
      return Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: downloading ? null : controller.downloadPdf,
              icon: downloading ? spinner() : const Icon(Icons.download_rounded),
              label: Text(TKeys.invoiceDownloadPdf.tr),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: previewing ? null : controller.openPreview,
              icon: previewing ? spinner() : const Icon(Icons.print_outlined),
              label: Text(TKeys.invoicePreview.tr),
            ),
          ),
        ],
      );
    });
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final IconData icon;

  const _SectionTitle(this.text, this.icon);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            text,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool copyable;

  const _InfoRow({
    required this.label,
    required this.value,
    this.copyable = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final display = value.trim().isEmpty ? '-' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              display,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (copyable && display != '-') ...[
            const SizedBox(width: 4),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _copy(context, value),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.copy_rounded,
                  size: 16,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

void _copy(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(TKeys.invoiceCopied.tr),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;
  final Color? color;

  const _AmountRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasize
        ? theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: color ?? theme.colorScheme.primary,
          )
        : theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: emphasize
                  ? theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)
                  : theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
            ),
          ),
          Text(value, style: style),
        ],
      ),
    );
  }
}

// ── Sections ────────────────────────────────────────────────────────────────

class _HeaderCard extends StatelessWidget {
  final InvoiceModel invoice;

  const _HeaderCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final title = invoice.title.isNotEmpty
        ? invoice.title
        : InvoiceFormat.typeLabel(invoice.paymentType);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [colorScheme.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onLongPress: () => _copy(context, invoice.invoiceNumber),
                      child: Text(
                        InvoiceFormat.digits(invoice.invoiceNumber),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: InvoiceStatusChip(status: invoice.status),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            TKeys.invoiceTotal.tr,
            style: theme.textTheme.labelMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            InvoiceFormat.money(invoice.total),
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  final InvoiceModel invoice;

  const _DetailsCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final billed = invoice.billedTo;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!billed.isEmpty) ...[
            _SectionTitle(TKeys.invoiceBilledTo.tr, Icons.person_outline),
            if (billed.name.isNotEmpty)
              Text(
                billed.name,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            if (billed.email.isNotEmpty)
              _InfoRow(label: TKeys.email.tr, value: billed.email),
            if (billed.phone.isNotEmpty)
              _InfoRow(
                label: TKeys.phone.tr,
                value: InvoiceFormat.digits(billed.phone),
              ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 14),
          ],
          _SectionTitle(TKeys.payment.tr, Icons.payments_outlined),
          _InfoRow(
            label: TKeys.invoiceType.tr,
            value: InvoiceFormat.typeLabel(invoice.paymentType),
          ),
          _InfoRow(
            label: TKeys.invoicePaidOn.tr,
            value: InvoiceFormat.date(invoice.date, withTime: true),
          ),
          _InfoRow(
            label: TKeys.paymentMethod.tr,
            value: InvoiceFormat.methodLabel(invoice.paymentMethod),
          ),
          _InfoRow(
            label: TKeys.transactionId.tr,
            value: invoice.transactionId,
            copyable: true,
          ),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  final InvoiceModel invoice;

  const _ItemsCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final headerStyle = theme.textTheme.labelMedium?.copyWith(
      color: colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w700,
    );
    final cellStyle = theme.textTheme.bodyMedium;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(TKeys.invoiceItems.tr, Icons.list_alt_rounded),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(TKeys.invoiceDescription.tr, style: headerStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    TKeys.invoiceQty.tr,
                    textAlign: TextAlign.center,
                    style: headerStyle,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    TKeys.invoiceAmount.tr,
                    textAlign: TextAlign.end,
                    style: headerStyle,
                  ),
                ),
              ],
            ),
          ),
          for (final item in invoice.items)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: colorScheme.borderColor),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.description.isEmpty ? '-' : item.description,
                          style: cellStyle?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (item.quantity != 1) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${TKeys.invoiceUnitPrice.tr}: '
                            '${InvoiceFormat.money(item.unitPrice)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      InvoiceFormat.number(item.quantity),
                      textAlign: TextAlign.center,
                      style: cellStyle,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      InvoiceFormat.money(item.amount),
                      textAlign: TextAlign.end,
                      style: cellStyle?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          _AmountRow(
            label: TKeys.invoiceSubtotal.tr,
            value: InvoiceFormat.money(invoice.subtotal),
          ),
          if (invoice.discount > 0)
            _AmountRow(
              label: invoice.couponCode.isNotEmpty
                  ? '${TKeys.discount.tr} (${invoice.couponCode})'
                  : TKeys.discount.tr,
              value: '- ${InvoiceFormat.money(invoice.discount)}',
              color: AppColors.success,
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1),
          ),
          _AmountRow(
            label: TKeys.invoiceTotal.tr,
            value: InvoiceFormat.money(invoice.total),
            emphasize: true,
          ),
        ],
      ),
    );
  }
}

class _RefundsCard extends StatelessWidget {
  final InvoiceModel invoice;

  const _RefundsCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(TKeys.invoiceRefunds.tr, Icons.undo_rounded),
          for (final refund in invoice.refunds)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          InvoiceFormat.date(refund.refundedAt, withTime: true),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        '- ${InvoiceFormat.money(refund.amount)}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (refund.method.isNotEmpty)
                    _InfoRow(
                      label: TKeys.paymentMethod.tr,
                      value: InvoiceFormat.methodLabel(refund.method),
                    ),
                  if (refund.transactionId.isNotEmpty)
                    _InfoRow(
                      label: TKeys.transactionId.tr,
                      value: refund.transactionId,
                      copyable: true,
                    ),
                ],
              ),
            ),
          _AmountRow(
            label: TKeys.invoiceRefundedAmount.tr,
            value: '- ${InvoiceFormat.money(invoice.refundedAmount)}',
            color: AppColors.error,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1),
          ),
          _AmountRow(
            label: TKeys.invoiceNetPaid.tr,
            value: InvoiceFormat.money(invoice.netAmount),
            emphasize: true,
          ),
        ],
      ),
    );
  }
}
