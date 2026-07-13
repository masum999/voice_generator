import 'dart:math';
import 'dart:typed_data';

import '../../core/constants.dart';
import 'wav_codec.dart';

/// Joins per-line speech segments into one track with configurable gaps,
/// fades, and optional crossfade — pure Dart, fully offline.
class AudioStitcher {
  const AudioStitcher({this.codec = const WavCodec()});

  final WavCodec codec;

  /// Concatenates [segments]. Between consecutive segments, [gapsMs] silence
  /// is inserted (one entry per boundary; falls back to [defaultGapMs]).
  PcmAudio stitch(
    List<PcmAudio> segments, {
    List<int>? gapsMs,
    int defaultGapMs = AppConstants.defaultGapMs,
    int fadeMs = AppConstants.defaultFadeMs,
    int crossfadeMs = 0,
    int sampleRate = AppConstants.outputSampleRate,
    bool normalize = true,
    bool trimSilence = true,
  }) {
    if (segments.isEmpty) {
      return PcmAudio(samples: Float32List(0), sampleRate: sampleRate);
    }

    final prepared = <Float32List>[];
    for (var seg in segments) {
      seg = seg.resample(sampleRate);
      if (trimSilence) seg = seg.trimSilence();
      prepared.add(_fadeEdges(seg.samples, (fadeMs * sampleRate / 1000).round()));
    }

    final crossfadeSamples = (crossfadeMs * sampleRate / 1000).round();
    var total = 0;
    for (var i = 0; i < prepared.length; i++) {
      total += prepared[i].length;
      if (i < prepared.length - 1) {
        final gap = ((gapsMs != null && i < gapsMs.length ? gapsMs[i] : defaultGapMs) *
                sampleRate /
                1000)
            .round();
        total += gap - min(crossfadeSamples, prepared[i].length);
      }
    }

    final out = Float32List(max(total, 0));
    var pos = 0;
    for (var i = 0; i < prepared.length; i++) {
      final seg = prepared[i];
      final overlap = i > 0 ? min(crossfadeSamples, seg.length) : 0;
      final start = max(pos - overlap, 0);
      for (var j = 0; j < seg.length; j++) {
        final idx = start + j;
        if (idx >= out.length) break;
        if (j < overlap) {
          final t = overlap == 0 ? 1.0 : j / overlap;
          out[idx] = out[idx] * (1 - t) + seg[j] * t;
        } else {
          out[idx] = seg[j];
        }
      }
      pos = start + seg.length;
      if (i < prepared.length - 1) {
        final gap = ((gapsMs != null && i < gapsMs.length ? gapsMs[i] : defaultGapMs) *
                sampleRate /
                1000)
            .round();
        pos += gap;
      }
    }

    var result = PcmAudio(samples: out, sampleRate: sampleRate);
    if (normalize) result = result.normalized();
    return result;
  }

  /// Applies a linear fade-in/out of [fadeSamples] at both edges.
  Float32List _fadeEdges(Float32List samples, int fadeSamples) {
    final n = samples.length;
    final f = min(fadeSamples, n ~/ 2);
    if (f <= 0) return samples;
    final out = Float32List.fromList(samples);
    for (var i = 0; i < f; i++) {
      final t = i / f;
      out[i] *= t;
      out[n - 1 - i] *= t;
    }
    return out;
  }
}
