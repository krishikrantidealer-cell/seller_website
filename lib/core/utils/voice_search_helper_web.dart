import 'dart:js_interop';
import 'dart:js_interop_unsafe';

typedef VoiceResultCallback = void Function(String transcript);
typedef VoiceErrorCallback = void Function(String message);

class VoiceSearchSession {
  final JSObject _recognition;
  bool _stopped = false;

  VoiceSearchSession(this._recognition);

  void stop() {
    if (_stopped) return;
    _stopped = true;
    try {
      _recognition.callMethod('abort'.toJS);
    } catch (_) {}
  }
}

class VoiceSearchHelper {
  VoiceSearchHelper._();

  static JSFunction? _getConstructor() {
    final g = globalContext;
    final sr = g.getProperty('SpeechRecognition'.toJS);
    if (sr.isA<JSFunction>()) return sr as JSFunction;
    final webkitSr = g.getProperty('webkitSpeechRecognition'.toJS);
    if (webkitSr.isA<JSFunction>()) return webkitSr as JSFunction;
    return null;
  }

  static bool get isSupported => _getConstructor() != null;

  static VoiceSearchSession? startListening({
    String lang = 'en-IN',
    required VoiceResultCallback onResult,
    required VoiceErrorCallback onError,
  }) {
    final ctor = _getConstructor();
    if (ctor == null) {
      onError('Voice search is not supported in this browser.');
      return null;
    }

    try {
      final recognition = ctor.callAsConstructor<JSObject>();
      recognition.setProperty('lang'.toJS, lang.toJS);
      recognition.setProperty('interimResults'.toJS, false.toJS);
      recognition.setProperty('maxAlternatives'.toJS, 1.toJS);

      bool settled = false;

      recognition.setProperty(
        'onresult'.toJS,
        ((JSObject event) {
          if (settled) return;
          try {
            final results = event.getProperty('results'.toJS);
            if (results.isA<JSObject>()) {
              final firstList = (results as JSObject).getProperty('0'.toJS);
              if (firstList.isA<JSObject>()) {
                final firstAlt = (firstList as JSObject).getProperty('0'.toJS);
                if (firstAlt.isA<JSObject>()) {
                  final transcript =
                      (firstAlt as JSObject).getProperty('transcript'.toJS);
                  if (transcript.isA<JSString>()) {
                    final text = (transcript as JSString).toDart.trim();
                    if (text.isNotEmpty) {
                      settled = true;
                      onResult(text);
                      return;
                    }
                  }
                }
              }
            }
          } catch (_) {}
        }).toJS,
      );

      recognition.setProperty(
        'onerror'.toJS,
        ((JSObject event) {
          if (settled) return;
          settled = true;
          String errCode = 'unknown';
          try {
            final e = event.getProperty('error'.toJS);
            if (e.isA<JSString>()) errCode = (e as JSString).toDart;
          } catch (_) {}
          if (errCode == 'not-allowed' || errCode == 'service-not-allowed') {
            onError('Microphone permission denied. Please allow mic access.');
          } else if (errCode == 'no-speech') {
            onError('No speech detected. Please try again.');
          } else if (errCode != 'aborted') {
            onError('Could not hear clearly ($errCode). Please try again.');
          }
        }).toJS,
      );

      recognition.setProperty(
        'onend'.toJS,
        (() {
          if (!settled) {
            settled = true;
            onError('No speech detected. Please try again.');
          }
        }).toJS,
      );

      recognition.callMethod('start'.toJS);
      return VoiceSearchSession(recognition);
    } catch (e) {
      onError('Unable to start voice search.');
      return null;
    }
  }
}
