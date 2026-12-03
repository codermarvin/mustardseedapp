import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../reading_plan/application/providers/app_providers.dart';
import '../../domain/bible_resource_service.dart';

/// Embedded Bible reader restricted strictly to trusted HTTPS hosts (`wol.jw.org`, `jw.org`).
///
/// Never executes arbitrary untrusted code or navigates outside the allowlist.
class TrustedBibleWebViewScreen extends ConsumerStatefulWidget {
  const TrustedBibleWebViewScreen({
    super.key,
    required this.initialUri,
    required this.title,
  });

  final Uri initialUri;
  final String title;

  @override
  ConsumerState<TrustedBibleWebViewScreen> createState() =>
      _TrustedBibleWebViewScreenState();
}

class _TrustedBibleWebViewScreenState
    extends ConsumerState<TrustedBibleWebViewScreen> {
  late final WebViewController _controller;
  late final Uri _safeUri;
  late Uri _lastRequestedUri;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _safeUri = BibleResourceService.isTrustedUri(widget.initialUri)
        ? widget.initialUri
        : Uri.parse(BibleResourceService.primaryBibleBaseUrl);
    _lastRequestedUri = _safeUri;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null && BibleResourceService.isTrustedUri(uri)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            final uri = Uri.tryParse(url);
            if (uri != null && BibleResourceService.isTrustedUri(uri)) {
              _lastRequestedUri = uri;
            }
            if (mounted) {
              setState(() {
                _isLoading = true;
                _errorMessage = null;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == false) return;
            if (mounted) {
              setState(() {
                _isLoading = false;
                _errorMessage =
                    'Unable to load online Bible resource (${error.description}). You can still track your reading offline.';
              });
            }
          },
        ),
      )
      ..loadRequest(_safeUri);
  }

  Future<void> _openInExternalBrowser() async {
    final launched = await ref
        .read(bibleResourceServiceProvider)
        .launchTrustedUrl(_safeUri);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open Bible link in external browser.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Open in External Browser',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: _openInExternalBrowser,
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_errorMessage != null)
            ColoredBox(
              color: theme.scaffoldBackgroundColor,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off_rounded, size: 48),
                      const SizedBox(height: 12),
                      Text(_errorMessage!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                _errorMessage = null;
                                _isLoading = true;
                              });
                              _controller.loadRequest(_lastRequestedUri);
                            },
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry'),
                          ),
                          FilledButton(
                            onPressed: _openInExternalBrowser,
                            child: const Text('Open in External Browser'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_isLoading) const LinearProgressIndicator(minHeight: 3),
        ],
      ),
    );
  }
}
