/// One way of speaking: a pitch and speed, and optionally a different voice installed on the phone.
class VoiceStyle {
  final String id, name, emoji;
  final double pitch, rate;

  /// Index into the phone's English voices (wraps around). null = the default voice.
  final int? engine;

  /// Points needed to unlock it. 0 = free. A friend's own starting voices unlock with the friend.
  final int price;
  const VoiceStyle(this.id, this.name, this.emoji, this.pitch, this.rate, {this.engine, this.price = 0});
}

class VoiceStyles {
  static const all = [
    VoiceStyle('sweet', 'Sweet', '🍬', 1.9, 1.0),
    VoiceStyle('excited', 'Excited', '🤩', 1.85, 1.3, engine: 2),
    VoiceStyle('chipmunk', 'Chipmunk', '🐿️', 2.0, 1.45, price: 40),
    VoiceStyle('cop', 'Officer', '👮', 1.45, 0.92, engine: 1, price: 40),
    VoiceStyle('sleepy', 'Sleepy', '😴', 1.5, 0.65, price: 30),
    VoiceStyle('opera', 'Opera', '🎭', 1.7, 0.6, engine: 3, price: 60),
    VoiceStyle('smooth', 'Smooth', '😏', 0.75, 0.88),
    VoiceStyle('deep', 'Deep', '🎸', 0.5, 0.8),
    VoiceStyle('whisper', 'Sly', '🤫', 0.9, 0.68, engine: 1, price: 40),
    VoiceStyle('radio', 'Radio host', '📻', 0.85, 1.12, engine: 2),
    VoiceStyle('giant', 'Giant', '🦣', 0.3, 0.7, price: 60),
    VoiceStyle('grumpy', 'Grumpy', '😒', 0.62, 0.95, engine: 3, price: 40),
  ];

  static VoiceStyle byId(String id) => all.firstWhere((s) => s.id == id, orElse: () => all.first);

  static List<VoiceStyle> resolve(List<String> ids) {
    final list = [for (final id in ids) byId(id)];
    return list.isEmpty ? [all.first] : list;
  }

  /// Defaults: both characters start with two voices, so they already sound mixed.
  static const owlDefault = ['radio', 'smooth'];
  static const hogDefault = ['excited', 'sweet'];
}
