import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/utils/localized_text.dart';
import '../../core/utils/safe_links.dart';
import '../../core/utils/translation_keys.dart';
import 'common_app_bar.dart';

/// Admin-managed legal page (privacy policy, terms...) from
/// `GET /legal-pages/public/:slug`, the same source the website renders at
/// `/<slug>`. Content is sanitized HTML with EN/BN variants; the language
/// follows the app locale and switches without a reload.
class LegalPageView extends StatefulWidget {
  final String slug;

  /// Translation key for the app bar until the page title loads.
  final String fallbackTitleKey;

  const LegalPageView({
    super.key,
    required this.slug,
    required this.fallbackTitleKey,
  });

  @override
  State<LegalPageView> createState() => _LegalPageViewState();
}

class _LegalPageViewState extends State<LegalPageView> {
  Map<String, dynamic>? _page;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final res = await ApiClient.instance.get(
        ApiEndpoints.legalPage(widget.slug),
      );
      final data = res.data is Map ? res.data['data'] : null;
      if (!mounted) return;
      setState(() {
        _page = data is Map ? Map<String, dynamic>.from(data) : null;
        _failed = _page == null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  String _pick(dynamic value) {
    if (value is! Map) return '';
    final en = value['EN']?.toString() ?? '';
    final bn = value['BN']?.toString() ?? '';
    return LocalizedText.pick(en.isNotEmpty ? en : bn, bn);
  }

  String _effectiveDate() {
    final raw = _page?['effectiveDate'] ?? _page?['updatedAt'];
    final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = _pick(_page?['title']);
    final html = _pick(_page?['content']);
    final date = _effectiveDate();

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_failed || html.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                TKeys.failedToLoadPage.tr,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(TKeys.retry.tr),
              ),
            ],
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            if (title.isNotEmpty)
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            if (date.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                date,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Html(
              data: html,
              onLinkTap: (url, _, __) {
                if (url != null) launchSafeUrl(url);
              },
              style: {
                'body': Style(
                  margin: Margins.zero,
                  padding: HtmlPaddings.zero,
                  color: colors.onSurface,
                  fontSize: FontSize(
                    theme.textTheme.bodyMedium?.fontSize ?? 14,
                  ),
                  lineHeight: const LineHeight(1.55),
                ),
              },
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: CommonAppBar(
        title: title.isNotEmpty ? title : widget.fallbackTitleKey.tr,
        showBack: true,
        showLanguageToggle: true,
      ),
      body: body,
    );
  }
}
