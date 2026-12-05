import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_assignment.dart';
import '../../domain/bible_resource_service.dart';

/// Embedded Bible reader restricted strictly to trusted HTTPS hosts (`wol.jw.org`, `jw.org`).
///
/// Never executes arbitrary untrusted code or navigates outside the allowlist.
class TrustedBibleWebViewScreen extends ConsumerStatefulWidget {
  const TrustedBibleWebViewScreen({
    super.key,
    required this.initialUri,
    required this.title,
    this.assignment,
    this.book,
    this.chapter,
  });

  final Uri initialUri;
  final String title;
  final ReadingAssignment? assignment;
  final String? book;
  final int? chapter;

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
  bool _isTearingDown = false;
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
            if (_isTearingDown) {
              return request.url == 'about:blank'
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent;
            }
            final uri = Uri.tryParse(request.url);
            if (uri != null && BibleResourceService.isTrustedUri(uri)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            if (_isTearingDown) return;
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
            if (_isTearingDown) return;
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            if (_isTearingDown) return;
            if (error.isForMainFrame == false) return;
            unawaited(
              ref.read(analyticsServiceProvider).logEvent(
                AnalyticsEventNames.webviewLoadError,
                parameters: {
                  'error_code': error.errorCode,
                  'error_type': error.errorType?.name ?? 'unknown',
                },
              ),
            );
            if (mounted) {
              setState(() {
                _isLoading = false;
                _errorMessage = context.l10n.webviewLoadError(
                  error.description,
                );
              });
            }
          },
        ),
      )
      ..loadRequest(_safeUri);
  }

  Future<void> _pauseWebViewMedia() async {
    try {
      await _controller.runJavaScript(
        'document.querySelectorAll("audio, video").forEach(function(el){'
        'try{el.pause();el.removeAttribute("src");el.load();}catch(e){}});',
      );
    } catch (_) {
      // Ignore if page/JS context is not ready or already torn down.
    }
  }

  void _teardownWebView() {
    if (_isTearingDown) return;
    _isTearingDown = true;
    unawaited(_cleanupController());
  }

  Future<void> _cleanupController() async {
    await _pauseWebViewMedia();
    try {
      await _controller.loadRequest(Uri.parse('about:blank'));
    } catch (_) {
      // Ignore platform errors during WebView disposal.
    }
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.disabled);
    } catch (_) {
      // Ignore platform errors during WebView disposal.
    }
    try {
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (_) => NavigationDecision.prevent,
        ),
      );
    } catch (_) {
      // Ignore platform errors during WebView disposal.
    }
  }

  @override
  void dispose() {
    _teardownWebView();
    super.dispose();
  }

  Future<void> _openInExternalBrowser({bool fromErrorState = false}) async {
    final analytics = ref.read(analyticsServiceProvider);
    unawaited(
      analytics.logEvent(
        AnalyticsEventNames.webviewOpenedExternal,
        parameters: {'from_error_state': fromErrorState},
      ),
    );
    final targetUri = BibleResourceService.isTrustedUri(_lastRequestedUri)
        ? _lastRequestedUri
        : _safeUri;
    final launched = await ref
        .read(bibleResourceServiceProvider)
        .launchTrustedUrl(targetUri);
    if (!launched) {
      unawaited(
        analytics.logEvent(
          AnalyticsEventNames.bibleLinkLaunchFailed,
          parameters: {'mode': 'read', 'source': 'bible_webview'},
        ),
      );
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.readingDetailExternalLinkError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final assignment = widget.assignment;
    final book = widget.book;
    final chapter = widget.chapter;
    final canTrackChapter =
        assignment != null && book != null && chapter != null;
    final appState = canTrackChapter ? ref.watch(mustardSeedProvider) : null;
    final isChapterRead =
        canTrackChapter &&
        appState!.isChapterRead(assignment.id, book, chapter);
    final isAssignmentCompleted =
        canTrackChapter && appState!.isAssignmentCompleted(assignment);

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          unawaited(_pauseWebViewMedia());
        }
      },
      child: Scaffold(
        appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (canTrackChapter)
            IconButton(
              tooltip: isAssignmentCompleted
                  ? l10n.webviewChapterReadTooltip
                  : (isChapterRead
                        ? l10n.webviewMarkChapterUnreadTooltip
                        : l10n.webviewMarkChapterReadTooltip),
              icon: Icon(
                isChapterRead
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
                color: isChapterRead ? theme.colorScheme.primary : null,
              ),
              onPressed: isAssignmentCompleted
                  ? null
                  : () async {
                      final nowRead = await ref
                          .read(mustardSeedProvider.notifier)
                          .toggleChapterRead(
                            assignment,
                            book: book,
                            chapter: chapter,
                            source: ReadingActionSource.bibleWebview,
                          );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            nowRead
                                ? l10n.webviewMarkedReadSnackBar(book, chapter)
                                : l10n.webviewMarkedUnreadSnackBar(
                                    book,
                                    chapter,
                                  ),
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
            ),
          IconButton(
            tooltip: l10n.webviewOpenExternal,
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
                              unawaited(
                                ref.read(analyticsServiceProvider).logEvent(
                                  AnalyticsEventNames.webviewRetried,
                                ),
                              );
                              setState(() {
                                _errorMessage = null;
                                _isLoading = true;
                              });
                              _controller.loadRequest(_lastRequestedUri);
                            },
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(l10n.commonRetry),
                          ),
                          FilledButton(
                            onPressed: () =>
                                _openInExternalBrowser(fromErrorState: true),
                            child: Text(l10n.webviewOpenExternal),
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
      ),
    );
  }
}
