/// Emotions supported by the speech pipeline. Neural engines that support
/// style control map these directly; simpler engines approximate them via
/// pitch/speed/energy adjustments.
enum Emotion {
  neutral,
  happy,
  angry,
  excited,
  calm,
  serious,
  sad,
  motivational,
  storytelling,
}

enum VoiceGender { male, female, neutral }

/// A reusable voice preset. `speakerId` is the speaker index inside a
/// multi-speaker TTS model (e.g. Piper/VITS `sid`); `systemVoiceName` is used
/// by the system TTS engine instead.
class VoiceProfile {
  const VoiceProfile({
    required this.id,
    required this.name,
    required this.gender,
    this.speakerId = 0,
    this.systemVoiceName,
    this.pitch = 1.0,
    this.speed = 1.0,
    this.emotion = Emotion.neutral,
    this.pauseMs = 350,
    this.energy = 1.0,
  });

  final String id;
  final String name;
  final VoiceGender gender;
  final int speakerId;
  final String? systemVoiceName;

  /// 0.5–2.0, 1.0 = natural.
  final double pitch;

  /// 0.5–2.0, 1.0 = natural.
  final double speed;
  final Emotion emotion;

  /// Silence appended after each of this speaker's lines.
  final int pauseMs;

  /// Loudness multiplier, 0.5–1.5.
  final double energy;

  VoiceProfile copyWith({
    String? name,
    VoiceGender? gender,
    int? speakerId,
    String? systemVoiceName,
    double? pitch,
    double? speed,
    Emotion? emotion,
    int? pauseMs,
    double? energy,
  }) =>
      VoiceProfile(
        id: id,
        name: name ?? this.name,
        gender: gender ?? this.gender,
        speakerId: speakerId ?? this.speakerId,
        systemVoiceName: systemVoiceName ?? this.systemVoiceName,
        pitch: pitch ?? this.pitch,
        speed: speed ?? this.speed,
        emotion: emotion ?? this.emotion,
        pauseMs: pauseMs ?? this.pauseMs,
        energy: energy ?? this.energy,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'gender': gender.name,
        'speakerId': speakerId,
        'systemVoiceName': systemVoiceName,
        'pitch': pitch,
        'speed': speed,
        'emotion': emotion.name,
        'pauseMs': pauseMs,
        'energy': energy,
      };

  factory VoiceProfile.fromJson(Map<dynamic, dynamic> json) => VoiceProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        gender: VoiceGender.values.byName(json['gender'] as String),
        speakerId: json['speakerId'] as int? ?? 0,
        systemVoiceName: json['systemVoiceName'] as String?,
        pitch: (json['pitch'] as num?)?.toDouble() ?? 1.0,
        speed: (json['speed'] as num?)?.toDouble() ?? 1.0,
        emotion: Emotion.values.byName(json['emotion'] as String? ?? 'neutral'),
        pauseMs: json['pauseMs'] as int? ?? 350,
        energy: (json['energy'] as num?)?.toDouble() ?? 1.0,
      );

  /// Built-in presets covering common roles.
  static const presets = <VoiceProfile>[
    VoiceProfile(id: 'young_male', name: 'Young Male', gender: VoiceGender.male, speakerId: 0, pitch: 1.05, speed: 1.05, energy: 1.1),
    VoiceProfile(id: 'old_male', name: 'Old Male', gender: VoiceGender.male, speakerId: 1, pitch: 0.85, speed: 0.9),
    VoiceProfile(id: 'young_female', name: 'Young Female', gender: VoiceGender.female, speakerId: 2, pitch: 1.15, speed: 1.05, energy: 1.1),
    VoiceProfile(id: 'narrator', name: 'Narrator', gender: VoiceGender.male, speakerId: 3, pitch: 0.95, speed: 0.95, emotion: Emotion.storytelling, pauseMs: 500),
    VoiceProfile(id: 'teacher', name: 'Teacher', gender: VoiceGender.female, speakerId: 4, pitch: 1.0, speed: 0.92, emotion: Emotion.serious, pauseMs: 450),
    VoiceProfile(id: 'child', name: 'Child', gender: VoiceGender.neutral, speakerId: 5, pitch: 1.35, speed: 1.1, emotion: Emotion.happy),
    VoiceProfile(id: 'news_anchor', name: 'News Anchor', gender: VoiceGender.male, speakerId: 6, pitch: 0.98, speed: 1.0, emotion: Emotion.serious, pauseMs: 300),
    VoiceProfile(id: 'podcast_host', name: 'Podcast Host', gender: VoiceGender.female, speakerId: 7, pitch: 1.02, speed: 1.05, emotion: Emotion.excited),
    VoiceProfile(id: 'doctor', name: 'Doctor', gender: VoiceGender.male, speakerId: 8, pitch: 0.95, speed: 0.9, emotion: Emotion.calm, pauseMs: 400),
    VoiceProfile(id: 'assistant', name: 'Assistant', gender: VoiceGender.female, speakerId: 9, pitch: 1.08, speed: 1.0, emotion: Emotion.calm),
  ];
}
