import 'package:flutter/material.dart';

import '../../../core/utils/app_constants.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/legal_page_view.dart';

/// Privacy policy, managed from the dashboard (same page as the website).
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) => const LegalPageView(
        slug: AppConstants.privacySlug,
        fallbackTitleKey: TKeys.privacyPolicy,
      );
}
