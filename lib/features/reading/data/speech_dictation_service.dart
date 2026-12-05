import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

typedef DictationResultCallback =
    void Function(String recognizedWords, bool isFinal);

/// Abstraction over platform speech-to-text for dictating personal reflections.
abstract class SpeechDictationService {
  bool get isListening;

  Future<bool> startListening({
    required DictationResultCallback onResult,
    VoidCallback? onDone,
    ValueChanged<String>? onError,
  });

  Future<void> stopListening();

  Future<void> cancelListening();
}

/// Platform implementation backed by `speech_to_text`.
class PlatformSpeechDictationService implements SpeechDictationService {
  PlatformSpeechDictationService({SpeechToText? speechToText})
    : _speech = speechToText ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  int _sessionGeneration = 0;
  int? _activeListeningGeneration;
  bool _cancelOnAbort = false;
  VoidCallback? _onDone;
  ValueChanged<String>? _onError;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<bool> startListening({
    required DictationResultCallback onResult,
    VoidCallback? onDone,
    ValueChanged<String>? onError,
  }) async {
    final generation = ++_sessionGeneration;
    _cancelOnAbort = false;
    _onDone = onDone;
    _onError = onError;

    try {
      if (!_initialized) {
        _initialized = await _speech.initialize(
          onStatus: (status) {
            final activeGeneration = _activeListeningGeneration;
            if (activeGeneration == null ||
                activeGeneration != _sessionGeneration) {
              return;
            }
            if (status == SpeechToText.doneStatus ||
                status == SpeechToText.notListeningStatus) {
              final doneCallback = _onDone;
              _activeListeningGeneration = null;
              _onDone = null;
              _onError = null;
              doneCallback?.call();
            }
          },
          onError: (error) {
            final activeGeneration = _activeListeningGeneration;
            if (activeGeneration == null ||
                activeGeneration != _sessionGeneration) {
              return;
            }
            final errorCallback = _onError;
            final doneCallback = _onDone;
            _activeListeningGeneration = null;
            _onDone = null;
            _onError = null;
            errorCallback?.call(error.errorMsg);
            doneCallback?.call();
          },
        );
      }

      if (generation != _sessionGeneration || !_initialized) {
        if (generation == _sessionGeneration) {
          _onDone = null;
          _onError = null;
        }
        return false;
      }

      _activeListeningGeneration = generation;
      await _speech.listen(
        onResult: (result) {
          if (generation != _sessionGeneration) return;
          onResult(result.recognizedWords, result.finalResult);
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
          listenFor: const Duration(minutes: 2),
          pauseFor: const Duration(seconds: 5),
        ),
      );

      if (generation != _sessionGeneration) {
        await _abortActivePlatformSession();
        return false;
      }
      return true;
    } catch (error, stackTrace) {
      if (generation == _sessionGeneration) {
        if (_activeListeningGeneration == generation) {
          _activeListeningGeneration = null;
        }
        _onDone = null;
        _onError = null;
      }
      developer.log(
        jsonEncode({
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'level': 'warn',
          'message': 'PlatformSpeechDictationService.startListening failed',
          'errorType': error.runtimeType.toString(),
          'errorMessage': error.toString(),
        }),
        name: 'PlatformSpeechDictationService',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<void> _abortActivePlatformSession() async {
    try {
      if (_initialized) {
        if (_cancelOnAbort) {
          await _speech.cancel();
        } else {
          await _speech.stop();
        }
      }
    } catch (_) {
      // Ignore platform stop/cancel errors during aborted startup.
    }
  }

  @override
  Future<void> stopListening() async {
    final generation = _sessionGeneration;
    _activeListeningGeneration = null;
    _cancelOnAbort = false;
    _onDone = null;
    _onError = null;
    try {
      if (_initialized && _speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {
      // Ignore platform stop errors during teardown.
    } finally {
      // Defer generation bump until after stop() flushes any final onResult
      // callback, unless startListening/cancelListening already bumped it.
      if (_sessionGeneration == generation) {
        _sessionGeneration++;
      }
    }
  }

  @override
  Future<void> cancelListening() async {
    _sessionGeneration++;
    _activeListeningGeneration = null;
    _cancelOnAbort = true;
    _onDone = null;
    _onError = null;
    try {
      if (_initialized && _speech.isListening) {
        await _speech.cancel();
      }
    } catch (_) {
      // Ignore platform cancel errors during teardown.
    }
  }
}
