import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/error/api_error.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../auth/repository/auth_repository.dart';
import '../../auth/utils/bd_phone.dart';

/// Change password, matching the web's Profile > Security tab
/// (ProfileHub.jsx SecuritySegment): it uses the verification-code flow, so
/// it also works for Google accounts that never set a password.
///   1. POST /auth/forgot-password  {email | phone}
///   2. POST /auth/reset-password   {email | phone, code, newPassword}
/// The API sets passwordChangedAt, which revokes every session issued before
/// it (including this one), so the user is signed out afterwards.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _requestFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _repository = AuthRepository();

  late final TextEditingController _identifierController;
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _codeSent = false;
  bool _submitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String _otpChannel = 'auto';
  // The email/phone the code was sent for (normalized)
  String _sentFor = '';

  @override
  void initState() {
    super.initState();
    final email = Get.find<LocalStorageService>().read<String>('user_email');
    _identifierController = TextEditingController(text: email ?? '');
    _repository.getResetOtpChannel().then((channel) {
      if (mounted) setState(() => _otpChannel = channel);
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String get _channelHint {
    switch (_otpChannel) {
      case 'sms':
        return TKeys.resetChannelSms.tr;
      case 'email':
        return TKeys.resetChannelEmail.tr;
      case 'both':
        return TKeys.resetChannelBoth.tr;
      default:
        return TKeys.resetChannelAuto.tr;
    }
  }

  Future<void> _requestCode() async {
    if (_requestFormKey.currentState?.validate() != true) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final raw = _identifierController.text.trim();
    final identifier = BdPhone.normalize(raw) ?? raw.toLowerCase();
    setState(() => _submitting = true);
    try {
      await _repository.forgotPassword(identifier);
      AppServices.showSuccess(TKeys.resetCodeSent.tr);
      if (!mounted) return;
      setState(() {
        _sentFor = identifier;
        _codeSent = true;
      });
    } catch (e) {
      AppServices.showError(
        apiErrorMessage(e, fallback: TKeys.couldNotSendCode.tr),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resendCode() async {
    setState(() => _submitting = true);
    try {
      await _repository.forgotPassword(_sentFor);
      AppServices.showSuccess(TKeys.resetCodeSent.tr);
    } catch (e) {
      AppServices.showError(
        apiErrorMessage(e, fallback: TKeys.couldNotSendCode.tr),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_resetFormKey.currentState?.validate() != true) return;
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() => _submitting = true);
    try {
      await _repository.resetPassword(
        _sentFor,
        _codeController.text.trim(),
        _passwordController.text,
      );
    } catch (e) {
      AppServices.showError(
        apiErrorMessage(e, fallback: TKeys.couldNotResetPassword.tr),
      );
      if (mounted) setState(() => _submitting = false);
      return;
    }

    // The server has revoked this session: sign out cleanly instead of
    // waiting for the next request to fail with 401. The token is already
    // invalid, so don't try to unregister the push device with it.
    await AppServices.clearSession(unregisterPush: false);
    AppServices.showSuccess(TKeys.passwordChangedSignIn.tr);
    Get.offAllNamed(AppRoutes.login);
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
    String? hint,
    String? helper,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 3,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: CommonAppBar(
        title: TKeys.changePassword.tr,
        showBack: true,
        showBell: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.key_outlined,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _codeSent
                              ? TKeys.codeSentTo.trParams({'target': _sentFor})
                              : TKeys.changePasswordInfo.tr,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (!_codeSent) _buildRequestForm() else _buildResetForm(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestForm() {
    return Form(
      key: _requestFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _identifierController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitting ? null : _requestCode(),
            decoration: _decoration(
              label: TKeys.emailOrPhone.tr,
              hint: TKeys.emailOrPhoneHint.tr,
              helper: _channelHint,
              icon: Icons.person_outline,
            ),
            validator: (v) {
              final val = v?.trim() ?? '';
              if (val.isEmpty) return TKeys.inputRequired.tr;
              if (!GetUtils.isEmail(val) && !BdPhone.isValid(val)) {
                return TKeys.inputInvalid.tr;
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          _primaryButton(TKeys.sendCode.tr, _requestCode),
        ],
      ),
    );
  }

  Widget _buildResetForm() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.next,
            decoration: _decoration(
              label: TKeys.verificationCode.tr,
              hint: '123456',
              icon: Icons.pin_outlined,
            ).copyWith(counterText: ''),
            validator: (v) =>
                (v ?? '').trim().length == 6 ? null : TKeys.enterOtp.tr,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            decoration: _decoration(
              label: TKeys.newPassword.tr,
              icon: Icons.lock_outline,
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return TKeys.newPasswordRequired.tr;
              if (v.length < 6) return TKeys.passwordMin.tr;
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmController,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitting ? null : _resetPassword(),
            decoration: _decoration(
              label: TKeys.confirmPassword.tr,
              icon: Icons.lock_outline,
              suffix: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return TKeys.confirmPasswordRequired.tr;
              }
              if (v != _passwordController.text) {
                return TKeys.passwordsDoNotMatch.tr;
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          _primaryButton(TKeys.resetPassword.tr, _resetPassword),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                          _codeSent = false;
                          _codeController.clear();
                          _passwordController.clear();
                          _confirmController.clear();
                        }),
                child: Text(TKeys.back.tr),
              ),
              TextButton(
                onPressed: _submitting ? null : _resendCode,
                child: Text(TKeys.resendOtp.tr),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(String label, Future<void> Function() onPressed) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: _submitting ? null : onPressed,
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _submitting
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colorScheme.onPrimary,
                ),
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
