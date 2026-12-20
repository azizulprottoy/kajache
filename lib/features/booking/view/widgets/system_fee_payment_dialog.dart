import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:kaj_ache/shared/widgets/app_network_image.dart';

import '../../../../core/utils/app_services.dart';
import '../../../../core/utils/translation_keys.dart';
import '../../../payments/gateway/gateway_models.dart';
import '../../../payments/gateway/gateway_option_tile.dart';
import '../../../payments/gateway/gateway_repository.dart';
import '../../../payments/models/payment_method_model.dart';
import '../../../payments/repository/payment_repository.dart';
import '../../../profile/repository/profile_repository.dart';

/// Result of the system fee dialog: the chosen method and, for mobile
/// banking, the transaction ID the customer entered. When [gateway] is set
/// the customer chose to pay online; the caller runs [GatewayCheckout].
class SystemFeePaymentResult {
  final String paymentMethod;
  final String transactionId;
  final PaymentGateway? gateway;

  const SystemFeePaymentResult({
    required this.paymentMethod,
    this.transactionId = '',
    this.gateway,
  });

  bool get isGateway => gateway != null;
}

/// Asks the customer to pay the bid placement (system) fee that publishes a
/// booking for bidding. Pops with a [SystemFeePaymentResult], or null when
/// the customer closes it.
///
/// Options: the built-in wallet (debited by the server) plus the admin-managed
/// payment methods from `/paymentMethod`, same as the website.
class SystemFeePaymentDialog extends StatefulWidget {
  final num systemFee;

  /// Overrides for reuse outside the bid placement fee (e.g. subscriptions).
  final String? title;
  final String? message;

  /// The server only debits the wallet for the system fee.
  final bool allowWallet;
  final bool showRefundGuarantee;

  const SystemFeePaymentDialog({
    super.key,
    required this.systemFee,
    this.title,
    this.message,
    this.allowWallet = true,
    this.showRefundGuarantee = true,
  });

  @override
  State<SystemFeePaymentDialog> createState() => _SystemFeePaymentDialogState();
}

class _SystemFeePaymentDialogState extends State<SystemFeePaymentDialog> {
  static const _wallet = 'wallet';

  final _formKey = GlobalKey<FormState>();
  final _transactionIdController = TextEditingController();
  // Null until the user picks; then [_defaultId] decides, like the web:
  // wallet if it covers the fee, else EPS, then bKash, then a manual method.
  String? _pickedId;
  List<PaymentMethodModel>? _methods;
  List<PaymentGateway> _gateways = const [];
  num? _walletBalance;
  bool _balanceLoading = true;

  bool get _hasSufficientWallet =>
      _walletBalance != null && _walletBalance! >= widget.systemFee;

  String? get _defaultId {
    if (widget.allowWallet && _hasSufficientWallet) return _wallet;
    if (_gateways.isNotEmpty) return _gateways.first.optionId;
    final methods = _methods;
    if (methods != null && methods.isNotEmpty) return methods.first.id;
    // Balance unknown (lookup failed): let the server judge the wallet
    if (widget.allowWallet && !_balanceLoading && _walletBalance == null) {
      return _wallet;
    }
    return null;
  }

  String? get _selectedId => _pickedId ?? _defaultId;

  bool get _isBangla => Get.locale?.languageCode == 'bn';

  PaymentMethodModel? get _selectedMethod =>
      _methods?.firstWhereOrNull((m) => m.id == _selectedId);

  PaymentGateway? get _selectedGateway =>
      PaymentGateway.fromOptionId(_selectedId);

  @override
  void initState() {
    super.initState();
    _loadMethods();
    _loadGateways();
    if (widget.allowWallet) {
      _loadWalletBalance();
    } else {
      _balanceLoading = false;
    }
  }

  Future<void> _loadWalletBalance() async {
    num? balance;
    try {
      balance = (await ProfileRepository().getMyProfile()).walletBalance;
    } catch (_) {
      // Unknown balance: wallet stays selectable, the server checks it
    }
    if (mounted) {
      setState(() {
        _walletBalance = balance;
        _balanceLoading = false;
      });
    }
  }

  Future<void> _loadGateways() async {
    final gateways = await GatewayRepository().availableGateways();
    if (mounted) setState(() => _gateways = gateways);
  }

  /// The fee is paid before bidding, so cash doesn't apply, and the wallet is
  /// already the built-in option.
  static bool _isFeeMethod(PaymentMethodModel method) {
    final name = method.name.trim().toLowerCase();
    return name != 'cash' && !name.contains('wallet');
  }

  Future<void> _loadMethods() async {
    List<PaymentMethodModel> methods = const [];
    try {
      methods = (await PaymentRepository().getFeePaymentMethods())
          .where(_isFeeMethod)
          .toList();
    } catch (_) {
      // Falls back to the wallet only
    }
    if (mounted) setState(() => _methods = methods);
  }

  @override
  void dispose() {
    _transactionIdController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_selectedId == null) return;
    final gateway = _selectedGateway;
    if (gateway != null) {
      Navigator.of(context).pop(
        SystemFeePaymentResult(
          paymentMethod: gateway.apiName,
          gateway: gateway,
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final method = _selectedMethod;
    Navigator.of(context).pop(
      SystemFeePaymentResult(
        paymentMethod: method?.name ?? _wallet,
        transactionId: method == null
            ? ''
            : _transactionIdController.text.trim(),
      ),
    );
  }

  Widget _methodIcon(PaymentMethodModel method, ColorScheme colors) {
    if (method.image.isEmpty) {
      return Icon(Icons.account_balance_outlined, color: colors.primary);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AppNetworkImage(
        method.image,
        width: 32,
        height: 32,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.account_balance_outlined, color: colors.primary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final methods = _methods;
    final selectedMethod = _selectedMethod;

    return AlertDialog(
      title: Text(widget.title ?? TKeys.publishYourRequest.tr),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.message ??
                    TKeys.systemFeeDialogInfo.trParams({
                      'fee': '${widget.systemFee}',
                    }),
                style: theme.textTheme.bodyMedium,
              ),
              if (widget.showRefundGuarantee) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 18,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          TKeys.refundGuarantee.trParams({
                            'fee': '${widget.systemFee}',
                          }),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(TKeys.paymentMethod.tr, style: theme.textTheme.titleSmall),
              RadioGroup<String>(
                groupValue: _selectedId,
                onChanged: (value) {
                  if (value != null) setState(() => _pickedId = value);
                },
                child: Column(
                  children: [
                    if (widget.allowWallet)
                      RadioListTile<String>(
                        value: _wallet,
                        // Disabled only when the balance is known to be short
                        enabled: _walletBalance == null || _hasSufficientWallet,
                        title: Text(TKeys.walletAccount.tr),
                        subtitle: _balanceLoading
                            ? Text(TKeys.checkingBalance.tr)
                            : _walletBalance == null
                            ? null
                            : Text(
                                TKeys.walletAvailableBalance.trParams({
                                  'amount': '$_walletBalance',
                                }),
                              ),
                        secondary: _balanceLoading || _walletBalance == null
                            ? Icon(
                                Icons.account_balance_wallet_outlined,
                                color: colors.primary,
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _hasSufficientWallet
                                      ? Colors.green.withValues(alpha: 0.12)
                                      : colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _hasSufficientWallet
                                      ? TKeys.instantLabel.tr
                                      : TKeys.lowBalance.tr,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: _hasSufficientWallet
                                        ? Colors.green.shade700
                                        : colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    for (final gateway in _gateways)
                      GatewayRadioTile(gateway: gateway),
                    if (methods == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      for (final method in methods)
                        RadioListTile<String>(
                          value: method.id,
                          title: Text(method.localizedName(_isBangla)),
                          subtitle: method.description.isEmpty
                              ? null
                              : Text(method.localizedDescription(_isBangla)),
                          secondary: _methodIcon(method, colors),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ),
                  ],
                ),
              ),
              if (_selectedGateway != null) ...[
                const SizedBox(height: 8),
                GatewayPayNote(gateway: _selectedGateway!),
              ],
              if (selectedMethod != null) ...[
                if (selectedMethod.account.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Send ৳${widget.systemFee} to ${selectedMethod.account}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          tooltip: 'Copy',
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: selectedMethod.account),
                            );
                            AppServices.showInfo('Copied');
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                TextFormField(
                  controller: _transactionIdController,
                  decoration: InputDecoration(
                    labelText: TKeys.transactionId.tr,
                    hintText: TKeys.transactionIdHint.tr,
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? TKeys.transactionIdRequired.tr
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(TKeys.cancel.tr),
        ),
        FilledButton(
          onPressed: _selectedId == null ? null : _submit,
          child: Text(TKeys.payNow.tr),
        ),
      ],
    );
  }
}
