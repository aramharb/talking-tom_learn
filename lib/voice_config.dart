/// The one place that decides how the app sounds. Change a value here (or swap the voice) and every
/// spoken line follows: the guides, the questions, the stories and the games.
///
/// The app speaks with the voices that are stored on the phone (never the internet), so the most
/// natural one the phone has is picked: a "neural" or high-quality local voice when it is
/// installed, the normal local voice otherwise.
class VoiceConfig {
  /// One consistent voice for the whole app. Set to true to give each guide its own mixed voices
  /// again (see voices.dart): pitch, speed and voice number then follow the guide's styles.
  static const bool characterVoices = false;

  /// The speech engine to prefer when the phone lets us choose (null = the phone's own choice).
  static const String? preferredEngine = 'com.google.android.tts';

  /// A calm pace that suits children (1.0 = normal; the engine scales it, see Voice).
  static const double rate = 0.82;

  /// A warm, friendly pitch (1.0 = the voice's own).
  static const double pitch = 1.1;

  /// Pieces of a voice's name that mark a nicer voice, best first. The first installed voice of the
  /// language that contains one of these is used (so the same voice is chosen every time);
  /// otherwise the first local voice. Examples are Google's local voice codes.
  static const List<String> preferredVoiceHints = [
    'neural',
    'x-tpf', // en-US female
    'x-iol', // en-US male
    'x-sfg',
    'x-gba', // en-GB
    'x-fre', // fr
    'x-eea', // es
  ];

  /// The voice to use among [names] (the phone's offline voices of one language), or null when the
  /// list is empty. Deterministic: the same list always gives the same voice.
  static int pickVoice(List<String> names) {
    if (names.isEmpty) return -1;
    for (final hint in preferredVoiceHints) {
      final i = names.indexWhere((n) => n.toLowerCase().contains(hint));
      if (i >= 0) return i;
    }
    return 0;
  }
}
