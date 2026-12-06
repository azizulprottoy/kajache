import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/utils/translation_keys.dart';
import '../../controllers/google_auth_controller.dart';

/// "or" divider followed by an outlined "Continue with Google" button.
/// [roleTitle] is read at tap time ('customer' or 'technician').
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.roleTitle});

  final String Function() roleTitle;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GoogleAuthController>();
    final colorScheme = Theme.of(context).colorScheme;
    final muted = colorScheme.onSurface.withOpacity(0.5);

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: muted.withOpacity(0.3))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(TKeys.orDivider.tr, style: TextStyle(color: muted)),
            ),
            Expanded(child: Divider(color: muted.withOpacity(0.3))),
          ],
        ),
        const SizedBox(height: 12),
        Obx(
          () => SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: controller.isLoading.value
                  ? null
                  : () => controller.signIn(roleTitle: roleTitle()),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                side: BorderSide(color: muted.withOpacity(0.4)),
              ),
              child: controller.isLoading.value
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colorScheme.primary,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const _GoogleMark(),
                        const SizedBox(width: 12),
                        Text(
                          TKeys.continueWithGoogle.tr,
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Simple "G" mark, so no image asset is needed.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFDADCE0)),
        color: Colors.white,
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF4285F4),
          fontWeight: FontWeight.w700,
          fontSize: 14,
          height: 1,
        ),
      ),
    );
  }
}
