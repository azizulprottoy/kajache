import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/utils/app_constants.dart';
import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/common_app_bar.dart';

/// Shows the gateway's hosted checkout page (EPS / bKash) in a WebView.
///
/// The gateway sends the browser to the API's /callback, which settles the
/// payment and then redirects to `{LANDING_URL}/payment/result?status=...`.
/// That last URL is caught here (it is never loaded) and the page pops with
/// its query parameters. Pops with null if the user closes the checkout.
class GatewayCheckoutPage extends StatefulWidget {
  const GatewayCheckoutPage({
    super.key,
    required this.checkoutUrl,
    required this.title,
  });

  final String checkoutUrl;
  final String title;

  @override
  State<GatewayCheckoutPage> createState() => _GatewayCheckoutPageState();
}

class _GatewayCheckoutPageState extends State<GatewayCheckoutPage> {
  late final WebViewController _controller;
  final RxBool _isLoading = true.obs;
  final RxBool _hasError = false.obs;
  bool _finished = false;

  /// Host of the API as the app reaches it (10.0.2.2 on the Android emulator).
  static final String _apiHost =
      Uri.tryParse(AppConstants.baseUrl)?.host ?? '';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          // Server redirects don't always pass through onNavigationRequest.
          onUrlChange: (change) => _checkForResult(change.url),
          onPageStarted: (url) {
            if (_checkForResult(url)) return;
            _hasError.value = false;
            _isLoading.value = true;
          },
          onPageFinished: (_) => _isLoading.value = false,
          onWebResourceError: (error) {
            if (_finished) return;
            if (error.isForMainFrame ?? true) {
              _hasError.value = true;
              _isLoading.value = false;
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  static bool _isResultUrl(Uri uri) =>
      uri.path.replaceAll(RegExp(r'/+$'), '').endsWith('/payment/result');

  /// Pops with the result page's query parameters. True if [url] was it.
  bool _checkForResult(String? url) {
    if (_finished || url == null) return _finished;
    final uri = Uri.tryParse(url);
    if (uri == null || !_isResultUrl(uri)) return false;
    _finished = true;
    if (mounted) Navigator.of(context).pop(uri.queryParameters);
    return true;
  }

  /// In development the server builds its callback URL from PUBLIC_API_URL,
  /// usually http://localhost:3000, which on the Android emulator means the
  /// emulator itself. Point it at the host the app uses for the API instead.
  Uri? _devLocalhostRewrite(Uri uri) {
    const loopback = {'localhost', '127.0.0.1'};
    if (!loopback.contains(uri.host) ||
        loopback.contains(_apiHost) ||
        _apiHost != '10.0.2.2') {
      return null;
    }
    return uri.replace(host: _apiHost);
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;

    if (_checkForResult(request.url)) return NavigationDecision.prevent;

    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'http' || scheme == 'https') {
      final rewritten = request.isMainFrame ? _devLocalhostRewrite(uri) : null;
      if (rewritten != null) {
        _controller.loadRequest(rewritten);
        return NavigationDecision.prevent;
      }
      return NavigationDecision.navigate;
    }
    if (scheme == 'about' || scheme == 'data' || scheme == 'blob') {
      return request.isMainFrame
          ? NavigationDecision.prevent
          : NavigationDecision.navigate;
    }

    // Payment pages can hand off to a banking/MFS app (bkash://, etc.).
    const blocked = {'javascript', 'file', 'content', 'intent'};
    if (request.isMainFrame && !blocked.contains(scheme)) {
      launchUrl(uri, mode: LaunchMode.externalApplication)
          .catchError((_) => false);
    }
    return NavigationDecision.prevent;
  }

  Future<void> _confirmClose() async {
    if (_finished) return;
    final leave = await AppServices.showConfirm(
      title: TKeys.cancelPaymentTitle.tr,
      message: TKeys.cancelPaymentMsg.tr,
    );
    if (leave == true && mounted && !_finished) {
      _finished = true;
      Navigator.of(context).pop();
    }
  }

  void _reload() {
    _hasError.value = false;
    _isLoading.value = true;
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
          return;
        }
        await _confirmClose();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: CommonAppBar(
          title: widget.title,
          showBack: false,
          showLanguageToggle: false,
          // Don't offer a way out mid-payment other than the close button
          showBell: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: TKeys.cancel.tr,
              onPressed: _confirmClose,
            ),
          ],
        ),
        body: Obx(() {
          if (_hasError.value) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      TKeys.failedToLoadPage.tr,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: Text(TKeys.retry.tr),
                    ),
                  ],
                ),
              ),
            );
          }
          return Stack(
            children: [
              WebViewWidget(controller: _controller),
              if (_isLoading.value)
                const Center(child: CircularProgressIndicator()),
            ],
          );
        }),
      ),
    );
  }
}
