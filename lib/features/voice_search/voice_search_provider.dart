import 'package:flutter/material.dart';

import '../../core/errors/error_handler.dart';
import 'voice_search_repository.dart';

class VoiceSearchProvider extends ChangeNotifier {
  VoiceSearchProvider({VoiceSearchRepository? repository})
    : _repository = repository ?? VoiceSearchRepository();

  final VoiceSearchRepository _repository;

  bool isListening = false;

  String recognizedText = '';

  String? errorMessage;

  Future<void> startListening() async {
    isListening = true;
    errorMessage = null;
    notifyListeners();

    try {
      recognizedText = await _repository.recognize();
      if (recognizedText.trim().isEmpty) {
        errorMessage = 'No speech detected. Try again or search by typing.';
      }
    } catch (e) {
      recognizedText = '';
      errorMessage = ErrorHandler.message(e);
    } finally {
      isListening = false;
      notifyListeners();
    }
  }
}
