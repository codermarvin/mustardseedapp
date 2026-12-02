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
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final safeUri = BibleResourceService.isTrustedUri(widget.initialUri)
        ? widget.initialUri
        : Uri.parse(BibleResourceService.primaryBibleBaseUrl);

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
          onPageStarted: (_) {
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
      ..loadRequest(safeUri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Open in External Browser',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () {
              ref
                  .read(bibleResourceServiceProvider)
                  .launchTrustedUrl(widget.initialUri);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        ref
                            .read(bibleResourceServiceProvider)
                            .launchTrustedUrl(widget.initialUri);
                      },
                      child: const Text('Open in External Browser'),
                    ),
                  ],
                ),
              ),
            )
          else
            WebViewWidget(controller: _controller),
          if (_isLoading)
            const LinearProgressIndicator(minHeight: 3),
        ],
      ),
    );
  }
}
