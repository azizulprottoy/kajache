import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/translation_keys.dart';
import 'gateway_models.dart';

/// Radio option for an online gateway, for use inside a `RadioGroup<String>`
/// whose values are payment-method ids. Its value is [PaymentGateway.optionId].
class GatewayRadioTile extends StatelessWidget {
  const GatewayRadioTile({super.key, required this.gateway, this.dense = true});

  final PaymentGateway gateway;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return RadioListTile<String>(
      value: gateway.optionId,
      title: Text('${gateway.title} · ${TKeys.payOnline.tr}'),
      subtitle: Text(gateway.subtitle),
      secondary: GatewayBadge(gateway: gateway),
      contentPadding: EdgeInsets.zero,
      dense: dense,
    );
  }
}

/// Selectable card for an online gateway, styled like the payment-method
/// cards in the booking / instant service / recruitment payment sheets.
class GatewayChoiceCard extends StatelessWidget {
  const GatewayChoiceCard({
    super.key,
    required this.gateway,
    required this.selected,
    required this.onTap,
  });

  final PaymentGateway gateway;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? colors.primary.withValues(alpha: 0.06)
              : colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? colors.primary
                : colors.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            GatewayBadge(gateway: gateway, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${gateway.title} · ${TKeys.payOnline.tr}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: selected ? colors.primary : colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    gateway.subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: colors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Small coloured badge standing in for the gateway logo (as on the web).
class GatewayBadge extends StatelessWidget {
  const GatewayBadge({super.key, required this.gateway, this.size = 32});

  final PaymentGateway gateway;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isBkash = gateway == PaymentGateway.bkash;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isBkash ? const Color(0xFFE2136E) : const Color(0xFF0B4DA2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isBkash ? 'bK' : 'EPS',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.34,
        ),
      ),
    );
  }
}

/// Note shown under the picker when a gateway is selected.
class GatewayPayNote extends StatelessWidget {
  const GatewayPayNote({super.key, required this.gateway});

  final PaymentGateway gateway;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              TKeys.gatewayRedirectNote.trParams({'gateway': gateway.title}),
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
