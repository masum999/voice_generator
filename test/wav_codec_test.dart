import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_generator/services/audio/audio_stitcher.dart';
import 'package:voice_generator/services/audio/wav_codec.dart';

PcmAudio sine(double freq, int ms, {int rate = 22050, double amp = 0.5}) {
  final n = rate * ms ~/ 1000;
  final samples = Float32List(n);
  for (var i = 0; i < n; i++) {
    samples[i] = amp * sin(2 * pi * freq * i / rate);
  }
  return PcmAudio(samples: samples, sampleRate: rate);
}

void main() {
  const codec = WavCodec();

  test('encode/decode roundtrip preserves audio', () {
    final original = sine(440, 100);
    final decoded = codec.decode(codec.encode(original));
    expect(decoded.sampleRate, original.sampleRate);
    expect(decoded.samples.length, original.samples.length);
    for (var i = 0; i < decoded.samples.length; i += 100) {
      expect(decoded.samples[i], closeTo(original.samples[i], 0.001));
    }
  });

  test('decode rejects non-WAV data', () {
    expect(() => codec.decode(Uint8List.fromList(List.filled(100, 0))),
        throwsFormatException);
  });

  test('resample changes length proportionally', () {
    final audio = sine(440, 100, rate: 44100);
    final resampled = audio.resample(22050);
    expect(resampled.sampleRate, 22050);
    expect(resampled.samples.length,
        closeTo(audio.samples.length / 2, 2));
  });

  test('normalized brings peak to target', () {
    final audio = sine(440, 50, amp: 0.2).normalized();
    final peak = audio.samples.map((s) => s.abs()).reduce(max);
    expect(peak, closeTo(0.891, 0.01));
  });

  test('trimSilence removes leading and trailing quiet samples', () {
    final tone = sine(440, 50);
    final padded = PcmAudio(
      samples: Float32List.fromList(
          [...Float32List(1000), ...tone.samples, ...Float32List(1000)]),
      sampleRate: tone.sampleRate,
    );
    final trimmed = padded.trimSilence();
    expect(trimmed.samples.length, lessThan(padded.samples.length - 1500));
  });

  group('AudioStitcher', () {
    const stitcher = AudioStitcher();

    test('inserts gaps between segments', () {
      final a = sine(440, 100);
      final b = sine(880, 100);
      final merged = stitcher.stitch([a, b],
          defaultGapMs: 200, trimSilence: false, fadeMs: 0);
      final expectedMs = 100 + 200 + 100;
      expect(merged.duration.inMilliseconds, closeTo(expectedMs, 10));
    });

    test('empty input yields empty audio', () {
      final merged = stitcher.stitch([]);
      expect(merged.samples, isEmpty);
    });

    test('crossfade shortens output vs plain gap', () {
      final a = sine(440, 200);
      final b = sine(880, 200);
      final plain = stitcher.stitch([a, b],
          defaultGapMs: 0, trimSilence: false, fadeMs: 0);
      final crossed = stitcher.stitch([a, b],
          defaultGapMs: 0, crossfadeMs: 100, trimSilence: false, fadeMs: 0);
      expect(crossed.samples.length, lessThan(plain.samples.length));
    });
  });
}
