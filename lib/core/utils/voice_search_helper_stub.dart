typedef VoiceResultCallback = void Function(String transcript);
typedef VoiceErrorCallback = void Function(String message);

class VoiceSearchSession {
  void stop() {}
}

class VoiceSearchHelper {
  VoiceSearchHelper._();

  static bool get isSupported => false;

  static VoiceSearchSession? startListening({
    String lang = 'en-IN',
    required VoiceResultCallback onResult,
    required VoiceErrorCallback onError,
  }) {
    onError('Voice search is not supported on this platform.');
    return null;
  }
}
