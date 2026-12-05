import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/analytics/analytics_service.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../data/speech_dictation_service.dart';

enum _ReflectionSaveStatus { idle, saving, saved }

/// Private local reflection card with debounced auto-save, voice dictation,
/// and undo/redo history.
class ReflectionEditorCard extends ConsumerStatefulWidget {
  const ReflectionEditorCard({
    super.key,
    required this.assignmentId,
    required this.initialContent,
    this.autoSaveDebounce = const Duration(milliseconds: 600),
  });

  final String assignmentId;
  final String initialContent;
  final Duration autoSaveDebounce;

  @override
  ConsumerState<ReflectionEditorCard> createState() =>
      _ReflectionEditorCardState();
}

class _ReflectionEditorCardState extends ConsumerState<ReflectionEditorCard> {
  static const int _maxHistoryDepth = 50;
  static const int _maxReflectionLength = 20000;
  static const Duration _typingBurstThreshold = Duration(milliseconds: 800);

  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  late final MustardSeedController _appController;
  late final SpeechDictationService _dictationService;
  late final AnalyticsService _analytics;

  final List<TextEditingValue> _undoStack = [];
  final List<TextEditingValue> _redoStack = [];
  late TextEditingValue _lastTrackedValue;
  DateTime? _lastTypingEditAt;

  Timer? _debounceTimer;
  late String _lastSavedText;
  late String _lastQueuedText;
  Future<void> _saveChain = Future<void>.value();
  _ReflectionSaveStatus _saveStatus = _ReflectionSaveStatus.idle;

  bool _isListening = false;
  bool _isStartingDictation = false;
  int _dictationGeneration = 0;
  bool _isApplyingProgrammaticChange = false;
  bool _usedTypingSinceSave = false;
  bool _usedDictationSinceSave = false;
  TextEditingValue? _dictationBaseValue;

  bool get _canUndo => _undoStack.isNotEmpty;
  bool get _canRedo => _redoStack.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _appController = ref.read(mustardSeedProvider.notifier);
    _dictationService = ref.read(speechDictationServiceProvider);
    _analytics = ref.read(analyticsServiceProvider);

    final initialValue = TextEditingValue(
      text: widget.initialContent,
      selection: TextSelection.collapsed(offset: widget.initialContent.length),
    );
    _textController = TextEditingController.fromValue(initialValue);
    _lastTrackedValue = initialValue;
    _lastSavedText = widget.initialContent;
    _lastQueuedText = widget.initialContent;
    _saveStatus = widget.initialContent.trim().isNotEmpty
        ? _ReflectionSaveStatus.saved
        : _ReflectionSaveStatus.idle;

    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChanged);
    _textController.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant ReflectionEditorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assignmentId != widget.assignmentId) {
      _finishDictationIfActive(
        commit: true,
        cancelPlatform: true,
        assignmentId: oldWidget.assignmentId,
        flushSave: false,
      );
      _flushSaveSync(oldWidget.assignmentId);
      _resetForContent(widget.initialContent);
    } else if (widget.initialContent != oldWidget.initialContent &&
        _textController.text == _lastSavedText &&
        widget.initialContent != _textController.text.trim()) {
      if (_isListening || _isStartingDictation) {
        _finishDictationIfActive(
          commit: false,
          cancelPlatform: true,
          assignmentId: widget.assignmentId,
          flushSave: false,
        );
      }
      _resetForContent(widget.initialContent);
    }
  }

  void _resetForContent(String content) {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _undoStack.clear();
    _redoStack.clear();
    _lastTypingEditAt = null;
    _dictationGeneration++;
    _dictationBaseValue = null;
    _isListening = false;
    _isStartingDictation = false;
    _usedTypingSinceSave = false;
    _usedDictationSinceSave = false;

    final nextValue = TextEditingValue(
      text: content,
      selection: TextSelection.collapsed(offset: content.length),
    );
    _isApplyingProgrammaticChange = true;
    _textController.value = nextValue;
    _isApplyingProgrammaticChange = false;

    _lastTrackedValue = nextValue;
    _lastSavedText = content;
    _lastQueuedText = content;
    _saveStatus = content.trim().isNotEmpty
        ? _ReflectionSaveStatus.saved
        : _ReflectionSaveStatus.idle;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    if (_isListening || _isStartingDictation) {
      _finishDictationIfActive(
        commit: _isListening,
        cancelPlatform: true,
        assignmentId: widget.assignmentId,
        flushSave: false,
      );
    }
    _flushSaveSync(widget.assignmentId);
    _focusNode.removeListener(_onFocusChanged);
    _textController.removeListener(_onTextChanged);
    _focusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      _flushSave();
    }
  }

  void _onTextChanged() {
    if (_isApplyingProgrammaticChange) return;

    final currentValue = _textController.value;
    if (currentValue.text == _lastTrackedValue.text) {
      _lastTrackedValue = currentValue;
      return;
    }

    final now = DateTime.now();
    final deltaLen = (currentValue.text.length - _lastTrackedValue.text.length)
        .abs();
    final isNewBurst =
        _undoStack.isEmpty ||
        _lastTypingEditAt == null ||
        now.difference(_lastTypingEditAt!) > _typingBurstThreshold ||
        deltaLen > 1 ||
        _endedWordBoundary(_lastTrackedValue.text, currentValue.text);

    if (isNewBurst) {
      _pushUndoSnapshot(_lastTrackedValue);
    }

    _redoStack.clear();
    _lastTrackedValue = currentValue;
    _lastTypingEditAt = now;
    _usedTypingSinceSave = true;

    _scheduleAutoSave();
    if (mounted) {
      setState(() {});
    }
  }

  bool _endedWordBoundary(String previous, String current) {
    if (current.length != previous.length + 1) return false;
    final lastChar = current[current.length - 1];
    return lastChar == ' ' || lastChar == '\n';
  }

  void _pushUndoSnapshot(TextEditingValue snapshot) {
    if (_undoStack.isNotEmpty && _undoStack.last.text == snapshot.text) {
      return;
    }
    _undoStack.add(snapshot);
    if (_undoStack.length > _maxHistoryDepth) {
      _undoStack.removeAt(0);
    }
  }

  void _scheduleAutoSave() {
    _debounceTimer?.cancel();
    final currentText = _textController.text;
    if (currentText == _lastSavedText && currentText == _lastQueuedText) {
      _saveStatus = currentText.trim().isNotEmpty
          ? _ReflectionSaveStatus.saved
          : _ReflectionSaveStatus.idle;
      return;
    }
    _saveStatus = _ReflectionSaveStatus.saving;
    _debounceTimer = Timer(widget.autoSaveDebounce, _flushSave);
  }

  String _consumeInputMethod() {
    final method = _usedDictationSinceSave && _usedTypingSinceSave
        ? 'mixed'
        : (_usedDictationSinceSave ? 'dictated' : 'typed');
    _usedTypingSinceSave = false;
    _usedDictationSinceSave = false;
    return method;
  }

  Future<void> _flushSave({String? assignmentId}) async {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    final targetAssignmentId = assignmentId ?? widget.assignmentId;
    final textToSave = _textController.text;
    if (targetAssignmentId == widget.assignmentId &&
        textToSave == _lastSavedText &&
        textToSave == _lastQueuedText) {
      if (mounted && _saveStatus == _ReflectionSaveStatus.saving) {
        setState(() {
          _saveStatus = textToSave.trim().isNotEmpty
              ? _ReflectionSaveStatus.saved
              : _ReflectionSaveStatus.idle;
        });
      }
      return;
    }

    if (targetAssignmentId == widget.assignmentId) {
      _lastQueuedText = textToSave;
    }
    final inputMethod = _consumeInputMethod();
    await _enqueueSave(
      targetAssignmentId,
      textToSave,
      inputMethod,
      notifyUiOnStart: true,
    );
  }

  void _flushSaveSync(String assignmentId) {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    final textToSave = _textController.text;
    if (textToSave == _lastSavedText && textToSave == _lastQueuedText) return;
    if (assignmentId == widget.assignmentId) {
      _lastQueuedText = textToSave;
    }
    final inputMethod = _consumeInputMethod();
    unawaited(
      _enqueueSave(
        assignmentId,
        textToSave,
        inputMethod,
        notifyUiOnStart: false,
      ),
    );
  }

  Future<void> _enqueueSave(
    String assignmentId,
    String textToSave,
    String inputMethod, {
    required bool notifyUiOnStart,
  }) {
    if (notifyUiOnStart && mounted && assignmentId == widget.assignmentId) {
      setState(() {
        _saveStatus = _ReflectionSaveStatus.saving;
      });
    }
    final future = _saveChain.catchError((_) {}).then((_) async {
      try {
        await _appController.saveReflection(
          assignmentId,
          textToSave,
          inputMethod: inputMethod,
        );
        if (assignmentId == widget.assignmentId) {
          _lastSavedText = textToSave;
        }
        if (mounted &&
            assignmentId == widget.assignmentId &&
            _textController.text == textToSave) {
          setState(() {
            _saveStatus = textToSave.trim().isNotEmpty
                ? _ReflectionSaveStatus.saved
                : _ReflectionSaveStatus.idle;
          });
        }
      } catch (error, stackTrace) {
        _logWarn('Failed to save reflection', error, stackTrace);
        if (assignmentId == widget.assignmentId &&
            _lastQueuedText == textToSave) {
          _lastQueuedText = _lastSavedText;
        }
        if (mounted && assignmentId == widget.assignmentId) {
          setState(() {
            _saveStatus = _ReflectionSaveStatus.idle;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.reflectionSaveError)),
          );
        }
      }
    });
    _saveChain = future;
    return future;
  }

  static void _logWarn(String message, Object error, StackTrace stackTrace) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'warn',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'ReflectionEditorCard',
      error: error,
      stackTrace: stackTrace,
    );
  }

  void _undo() {
    if (_isListening) {
      _finishDictationIfActive(commit: true, cancelPlatform: true);
    }
    if (!_canUndo) return;

    final previous = _undoStack.removeLast();
    _redoStack.add(_textController.value);
    _applyProgrammaticValue(previous);
    _lastTrackedValue = previous;
    _lastTypingEditAt = null;
    _scheduleAutoSave();
    setState(() {});
  }

  void _redo() {
    if (_isListening) {
      _finishDictationIfActive(commit: true, cancelPlatform: true);
    }
    if (!_canRedo) return;

    final next = _redoStack.removeLast();
    _undoStack.add(_textController.value);
    _applyProgrammaticValue(next);
    _lastTrackedValue = next;
    _lastTypingEditAt = null;
    _scheduleAutoSave();
    setState(() {});
  }

  void _applyProgrammaticValue(TextEditingValue value) {
    _isApplyingProgrammaticChange = true;
    _textController.value = value;
    _isApplyingProgrammaticChange = false;
  }

  Future<void> _toggleDictation() async {
    if (_isStartingDictation) return;
    if (_isListening) {
      await _stopDictation();
      return;
    }

    final generation = ++_dictationGeneration;
    _isStartingDictation = true;
    final startAssignmentId = widget.assignmentId;
    _dictationBaseValue = _textController.value;
    if (mounted) {
      setState(() {});
    }

    try {
      final started = await _dictationService.startListening(
        onResult: (recognizedWords, isFinal) {
          if (generation != _dictationGeneration) return;
          _onDictationResult(recognizedWords, isFinal);
        },
        onDone: () {
          if (generation != _dictationGeneration) return;
          _onDictationDone();
        },
        onError: (message) {
          if (generation != _dictationGeneration) return;
          _onDictationError(message);
        },
      );

      if (!mounted ||
          generation != _dictationGeneration ||
          widget.assignmentId != startAssignmentId) {
        if (started && !_isStartingDictation && !_isListening) {
          await _dictationService.cancelListening();
        }
        return;
      }
      if (!started) {
        _dictationBaseValue = null;
        unawaited(
          _analytics.logEvent(
            AnalyticsEventNames.dictationFailed,
            parameters: {'reason': 'permission_or_unavailable'},
          ),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.reflectionDictationUnavailable)),
        );
        return;
      }

      unawaited(
        _analytics.logEvent(
          AnalyticsEventNames.dictationStarted,
          parameters: {'assignment_id': startAssignmentId},
        ),
      );
      setState(() {
        _isListening = true;
      });
    } finally {
      if (generation == _dictationGeneration) {
        _isStartingDictation = false;
        if (mounted) {
          setState(() {});
        }
      }
    }
  }

  void _onDictationResult(String recognizedWords, bool isFinal) {
    if (!mounted || (!_isListening && !_isStartingDictation)) return;
    final base = _dictationBaseValue ?? _textController.value;
    var updated = composeDictatedText(base, recognizedWords);
    if (updated.text.length > _maxReflectionLength) {
      final truncated = updated.text.substring(0, _maxReflectionLength);
      updated = TextEditingValue(
        text: truncated,
        selection: TextSelection.collapsed(
          offset: updated.selection.baseOffset.clamp(0, truncated.length),
        ),
      );
    }
    _applyProgrammaticValue(updated);

    if (isFinal) {
      _finishDictationIfActive(commit: true, cancelPlatform: false);
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _onDictationDone() {
    if (!mounted || (!_isListening && !_isStartingDictation)) return;
    _finishDictationIfActive(commit: true, cancelPlatform: false);
    setState(() {});
  }

  void _onDictationError(String message) {
    if (!mounted || (!_isListening && !_isStartingDictation)) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.dictationFailed,
        parameters: {'reason': 'platform_error'},
      ),
    );
    _finishDictationIfActive(commit: true, cancelPlatform: false);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.reflectionDictationStopped(message))),
    );
  }

  Future<void> _stopDictation() async {
    final generation = _dictationGeneration;
    await _dictationService.stopListening();
    if (generation == _dictationGeneration) {
      _finishDictationIfActive(commit: true, cancelPlatform: false);
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _finishDictationIfActive({
    required bool commit,
    required bool cancelPlatform,
    String? assignmentId,
    bool flushSave = true,
  }) {
    final targetAssignmentId = assignmentId ?? widget.assignmentId;
    _dictationGeneration++;
    if (cancelPlatform) {
      unawaited(_dictationService.cancelListening());
    }
    if (!_isListening && !_isStartingDictation && _dictationBaseValue == null) {
      return;
    }

    final base = _dictationBaseValue;
    _isListening = false;
    _isStartingDictation = false;
    _dictationBaseValue = null;

    final hadTextInserted =
        commit && base != null && _textController.text != base.text;
    unawaited(
      _analytics.logEvent(
        AnalyticsEventNames.dictationCompleted,
        parameters: {
          'assignment_id': targetAssignmentId,
          'had_text_inserted': hadTextInserted,
        },
      ),
    );

    if (hadTextInserted) {
      _usedDictationSinceSave = true;
      _pushUndoSnapshot(base);
      _redoStack.clear();
      _lastTrackedValue = _textController.value;
      _lastTypingEditAt = null;
      if (flushSave) {
        unawaited(_flushSave(assignmentId: targetAssignmentId));
      }
    }
  }

  /// Inserts or appends [spoken] into [base] with clean spacing.
  @visibleForTesting
  static TextEditingValue composeDictatedText(
    TextEditingValue base,
    String spoken,
  ) {
    final trimmed = spoken.trim();
    if (trimmed.isEmpty) return base;

    final selection = base.selection;
    final hasValidSelection =
        selection.isValid &&
        selection.start >= 0 &&
        selection.end <= base.text.length;
    final start = hasValidSelection ? selection.start : base.text.length;
    final end = hasValidSelection ? selection.end : base.text.length;

    final before = base.text.substring(0, start);
    final after = base.text.substring(end);

    final needsLeadingSpace =
        before.isNotEmpty && !RegExp(r'\s$').hasMatch(before);
    final needsTrailingSpace =
        after.isNotEmpty && !RegExp(r'^\s').hasMatch(after);

    final inserted =
        '${needsLeadingSpace ? ' ' : ''}$trimmed${needsTrailingSpace ? ' ' : ''}';
    final nextText = '$before$inserted$after';
    final cursorOffset = before.length + inserted.length;

    return TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.reflectionTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _buildStatusBadge(theme, l10n),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _textController,
              focusNode: _focusNode,
              readOnly: _isListening,
              maxLength: _maxReflectionLength,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) {
                if (currentLength < 18000 || maxLength == null) return null;
                return Text(
                  '$currentLength / $maxLength',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                );
              },
              minLines: 4,
              maxLines: 6,
              style: AppTypography.scriptureText(
                context,
                fontSize: 16,
                height: 1.5,
              ),
              decoration: InputDecoration(hintText: l10n.reflectionHint),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: l10n.reflectionUndoTooltip,
                  onPressed: _canUndo ? _undo : null,
                  icon: const Icon(Icons.undo_rounded, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: l10n.reflectionRedoTooltip,
                  onPressed: _canRedo ? _redo : null,
                  icon: const Icon(Icons.redo_rounded, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
                const Spacer(),
                Tooltip(
                  message: _isListening
                      ? l10n.reflectionStopDictationTooltip
                      : l10n.reflectionStartDictationTooltip,
                  child: _isListening
                      ? FilledButton.tonalIcon(
                          onPressed: _isStartingDictation
                              ? null
                              : _toggleDictation,
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.errorContainer,
                            foregroundColor: theme.colorScheme.onErrorContainer,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.stop_circle_rounded, size: 18),
                          label: Text(l10n.reflectionStopButton),
                        )
                      : TextButton.icon(
                          onPressed: _isStartingDictation
                              ? null
                              : _toggleDictation,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.mic_none_rounded, size: 18),
                          label: Text(l10n.reflectionDictateButton),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(ThemeData theme, AppLocalizations l10n) {
    if (_isListening) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mic_rounded, size: 14, color: theme.colorScheme.error),
          const SizedBox(width: 4),
          Text(
            l10n.reflectionStatusListening,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    switch (_saveStatus) {
      case _ReflectionSaveStatus.idle:
        return const SizedBox.shrink();
      case _ReflectionSaveStatus.saving:
        return Text(
          l10n.reflectionStatusSaving,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        );
      case _ReflectionSaveStatus.saved:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_rounded,
              size: 14,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 3),
            Text(
              l10n.reflectionStatusSaved,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
    }
  }
}
