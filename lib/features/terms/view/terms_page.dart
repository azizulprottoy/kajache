import 'package:flutter/material.dart';

import '../../../core/utils/app_constants.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/legal_page_view.dart';

/// Terms & conditions, managed from the dashboard (same page as the website).
class TermsConditionPage extends StatelessWidget {
  const TermsConditionPage({super.key});

  @override
  Widget build(BuildContext context) => const LegalPageView(
        slug: AppConstants.termsSlug,
        fallbackTitleKey: TKeys.termsConditions,
      );
}
