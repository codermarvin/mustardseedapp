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
    _onDone = onDone;
    _onError = onError;

    try {
      if (!_initialized) {
        _initialized = await _speech.initialize(
          onStatus: (status) {
            if (status == SpeechToText.doneStatus ||
                status == SpeechToText.notListeningStatus) {
              _onDone?.call();
            }
          },
          onError: (error) {
            _onError?.call(error.errorMsg);
            _onDone?.call();
          },
        );
      }

      if (!_initialized) {
        return false;
      }

      await _speech.listen(
        onResult: (result) {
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
      return true;
    } catch (e) {
      _onError?.call(e.toString());
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    try {
      if (_initialized && _speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {
      // Ignore platform stop errors during teardown.
    }
  }

  @override
  Future<void> cancelListening() async {
    try {
      if (_initialized && _speech.isListening) {
        await _speech.cancel();
      }
    } catch (_) {
      // Ignore platform cancel errors during teardown.
    }
  }
}
