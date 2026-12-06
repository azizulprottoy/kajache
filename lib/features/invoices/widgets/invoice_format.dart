import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/translation_keys.dart';

/// Locale-aware formatting used by the invoice screens. In Bangla, digits are
/// rendered as Bangla numerals.
class InvoiceFormat {
  InvoiceFormat._();

  static bool get _isBn => Get.locale?.languageCode == 'bn';

  static const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  static String digits(String input) {
    if (!_isBn) return input;
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final d = int.tryParse(ch);
      buffer.write(d != null && ch.codeUnitAt(0) < 128 ? _bnDigits[d] : ch);
    }
    return buffer.toString();
  }

  /// `৳1,250` / `৳1,250.50` (Bangla numerals when the locale is Bangla).
  static String money(num amount) {
    final rounded = (amount * 100).round() / 100;
    return digits(formatTaka(rounded));
  }

  static String number(num value) {
    final text = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
    return digits(text);
  }

  static String date(DateTime? value, {bool withTime = false}) {
    if (value == null) return '-';
    if (_isBn) {
      var text = DateFormat(withTime ? 'dd/MM/yyyy, hh:mm a' : 'dd/MM/yyyy')
          .format(value);
      text = text.replaceAll('AM', 'পূর্বাহ্ণ').replaceAll('PM', 'অপরাহ্ণ');
      return digits(text);
    }
    return DateFormat(withTime ? 'dd MMM yyyy, hh:mm a' : 'dd MMM yyyy')
        .format(value);
  }

  static String typeLabel(String paymentType) {
    switch (paymentType) {
      case 'system_fee':
        return TKeys.invoiceTypeSystemFee.tr;
      case 'booking_fee':
        return TKeys.invoiceTypeBookingFee.tr;
      case 'instant_service_fee':
        return TKeys.invoiceTypeInstantServiceFee.tr;
      case 'recruitment_fee':
        return TKeys.invoiceTypeRecruitmentFee.tr;
      case 'subscription_fee':
        return TKeys.invoiceTypeSubscriptionFee.tr;
      default:
        return TKeys.invoiceTypeOther.tr;
    }
  }

  static IconData typeIcon(String paymentType) {
    switch (paymentType) {
      case 'system_fee':
        return Icons.gavel_rounded;
      case 'booking_fee':
        return Icons.handyman_outlined;
      case 'instant_service_fee':
        return Icons.bolt_outlined;
      case 'recruitment_fee':
        return Icons.badge_outlined;
      case 'subscription_fee':
        return Icons.workspace_premium_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  static String methodLabel(String method) {
    final m = method.trim();
    if (m.isEmpty) return '-';
    switch (m.toLowerCase()) {
      case 'bkash':
        return 'bKash';
      case 'nagad':
        return 'Nagad';
      case 'rocket':
        return 'Rocket';
      case 'eps':
        return 'EPS';
      case 'cash':
        return TKeys.cash.tr;
    }
    return m
        .split(RegExp(r'[_\s]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  static ({String label, Color color}) status(String status) {
    switch (status) {
      case 'refunded':
        return (label: TKeys.invoiceStatusRefunded.tr, color: AppColors.error);
      case 'partially_refunded':
        return (
          label: TKeys.invoiceStatusPartiallyRefunded.tr,
          color: AppColors.warning,
        );
      default:
        return (label: TKeys.invoiceStatusPaid.tr, color: AppColors.success);
    }
  }
}

class InvoiceStatusChip extends StatelessWidget {
  final String status;

  const InvoiceStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final info = InvoiceFormat.status(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        info.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: info.color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
