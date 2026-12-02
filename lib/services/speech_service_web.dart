import 'dart:js_interop';

@JS('window.speechSynthesis')
external JSObject? get _speechSynthesis;

@JS('SpeechSynthesisUtterance')
extension type _SpeechSynthesisUtterance._(JSObject _) implements JSObject {
  external factory _SpeechSynthesisUtterance(String text);
  external set lang(String value);
  external set rate(double value);
  external set pitch(double value);
}

extension type _SpeechSynthesis(JSObject _) implements JSObject {
  external void cancel();
  external void speak(_SpeechSynthesisUtterance utterance);
}

class SpeechService {
  static bool speak(String text, {required String lang}) {
    try {
      final synthObj = _speechSynthesis;
      if (synthObj == null) return false;
      final synth = _SpeechSynthesis(synthObj);
      synth.cancel();
      final utterance = _SpeechSynthesisUtterance(text);
      utterance.lang = lang;
      utterance.rate = 0.92;
      utterance.pitch = 1.0;
      synth.speak(utterance);
      return true;
    } catch (_) {
      return false;
    }
  }

  static void stop() {
    try {
      final synthObj = _speechSynthesis;
      if (synthObj == null) return;
      _SpeechSynthesis(synthObj).cancel();
    } catch (_) {}
  }
}
