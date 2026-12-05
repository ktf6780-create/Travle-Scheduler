import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SpeechService {
  static final FlutterTts _tts = FlutterTts();
  static bool _initialized = false;

  static Future<void> _ensureInit() async {
    if (_initialized) return;
    try {
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(kIsWeb ? 0.92 : 0.45);
      await _tts.setPitch(1.0);
      _initialized = true;
    } catch (_) {}
  }

  static Future<bool> speak(String text, {required String lang}) async {
    try {
      await _ensureInit();
      await _tts.stop();
      await _tts.setLanguage(lang);
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
