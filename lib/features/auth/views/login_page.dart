import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kaj_ache/core/utils/translation_keys.dart';
import '../controllers/login_controller.dart';
import '../controllers/register_controller.dart';
import 'widgets/google_sign_in_button.dart';
import '../../../app/routes/app_routes.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Owned by the page so two LoginPage instances never share one GlobalKey.
  final _formKey = GlobalKey<FormState>();

  LoginController get controller => Get.find<LoginController>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Opened from the guest app bar: offer a way back. Opened after logout
    // (nothing behind it): offer to browse as a guest instead.
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: canPop
          ? AppBar(
              backgroundColor: colorScheme.surface,
              elevation: 0,
              leading: CloseButton(color: colorScheme.onSurface),
            )
          : null,

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: canPop ? 60 : 150),
              Image.asset(
                'assets/images/logo.png',
                height: 100,
                fit: BoxFit.contain,
              ),
              SizedBox(height: 100),
              Text(
                TKeys.welcomeBack.tr,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),

              const SizedBox(height: 32),

              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: controller.inputController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: TKeys.emailOrPhone.tr,
                        hintText: TKeys.emailOrPhoneHint.tr,
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return TKeys.inputRequired.tr;
                        }
                        final val = v.trim();
                        if (!GetUtils.isEmail(val) &&
                            !GetUtils.isPhoneNumber(val)) {
                          return TKeys.inputInvalid.tr;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    Obx(
                      () => TextFormField(
                        controller: controller.passwordController,
                        obscureText: controller.obscurePassword.value,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => controller.login(_formKey),
                        decoration: InputDecoration(
                          labelText: TKeys.password.tr,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              controller.obscurePassword.value
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: controller.toggleObscurePassword,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return TKeys.passwordRequired.tr;
                          }
                          if (v.length < 6) return TKeys.passwordMin.tr;
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ),

              Row(
                children: [
                  Obx(
                    () => Checkbox(
                      value: controller.rememberMe.value,
                      onChanged: (v) => controller.rememberMe.value = v ?? false,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => controller.rememberMe.toggle(),
                      child: Text(
                        TKeys.rememberMe.tr,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colorScheme.onSurface.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed(
                      AppRoutes.forgotPasswordEmail,
                      arguments: controller.inputController.text.trim(),
                    ),
                    child: Text(
                      TKeys.forgotPassword.tr,
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              Obx(
                () => SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: controller.isLoading.value
                        ? null
                        : () => controller.login(_formKey),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: controller.isLoading.value
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : Text(
                            TKeys.login.tr,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.onPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Existing Google users sign in with their own role; a new
              // account made from here becomes a customer (same default as
              // the web login). Technicians can pick their role on Register.
              GoogleSignInButton(roleTitle: () => 'customer'),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    TKeys.noAccount.tr,
                    style: TextStyle(
                      color: colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed(AppRoutes.register),
                    child: Text(
                      TKeys.signUp.tr,
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (!canPop)
                TextButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.main, arguments: UserType.buyer),
                  child: Text(
                    TKeys.browseWithoutLogin.tr,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
