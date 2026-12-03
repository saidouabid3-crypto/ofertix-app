import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

/// Turns speech into a search phrase.
///
/// [recognizer] lets tests supply text without the microphone.
class VoiceSearchService {
  VoiceSearchService({Future<String> Function()? recognizer})
    : _recognizer = recognizer;

  final Future<String> Function()? _recognizer;
  final SpeechToText _speech = SpeechToText();

  Future<String> recognize() {
    final custom = _recognizer;
    if (custom != null) return custom();
    return _recognizeOnDevice();
  }

  Future<String> listen() => recognize();

  Future<String> _recognizeOnDevice() async {
    final available = await _speech.initialize();
    if (!available) {
      throw StateError('Voice search is not available on this device.');
    }

    final latest = StringBuffer();
    final done = Completer<String>();

    await _speech.listen(
      onResult: (result) {
        latest
          ..clear()
          ..write(result.recognizedWords);
        if (result.finalResult && !done.isCompleted) {
          done.complete(latest.toString());
        }
      },
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        cancelOnError: true,
        listenMode: ListenMode.search,
      ),
    );

    final text = await done.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => latest.toString(),
    );
    if (_speech.isListening) {
      await _speech.stop();
    }
    return text.trim();
  }
}
