import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/utils/app_constants.dart';
import '../../../shared/widgets/common_app_bar.dart';

/// Shows the printable HTML invoice (GET /invoice/:id/html), like the web's
/// print preview. The HTML is fetched with the app's auth, then rendered
/// locally, so no token is ever put in a URL.
class InvoicePreviewPage extends StatefulWidget {
  final String title;
  final String html;

  const InvoicePreviewPage({super.key, required this.title, required this.html});

  @override
  State<InvoicePreviewPage> createState() => _InvoicePreviewPageState();
}

class _InvoicePreviewPageState extends State<InvoicePreviewPage> {
  late final WebViewController _controller;
  final RxBool _isLoading = true.obs;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _isLoading.value = false,
          // Read-only preview: don't follow links away from the invoice.
          onNavigationRequest: (request) => request.url.startsWith('about:') ||
                  request.url.startsWith('data:')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ),
      )
      ..loadHtmlString(widget.html, baseUrl: AppConstants.baseUrl);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CommonAppBar(title: widget.title),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          Obx(() => _isLoading.value
              ? const Center(child: CircularProgressIndicator())
              : const SizedBox.shrink()),
        ],
      ),
    );
  }
}
