import 'dart:math';
import 'dart:typed_data';

/// Decoded PCM audio held as float samples in [-1, 1].
class PcmAudio {
  PcmAudio({required this.samples, required this.sampleRate});

  final Float32List samples;
  final int sampleRate;

  Duration get duration =>
      Duration(microseconds: (samples.length / sampleRate * 1e6).round());

  /// Naive linear resampling — adequate for speech at nearby rates.
  PcmAudio resample(int targetRate) {
    if (targetRate == sampleRate || samples.isEmpty) {
      return PcmAudio(samples: samples, sampleRate: targetRate);
    }
    final ratio = sampleRate / targetRate;
    final outLen = (samples.length / ratio).floor();
    final out = Float32List(outLen);
    for (var i = 0; i < outLen; i++) {
      final srcPos = i * ratio;
      final i0 = srcPos.floor();
      final i1 = min(i0 + 1, samples.length - 1);
      final frac = srcPos - i0;
      out[i] = samples[i0] * (1 - frac) + samples[i1] * frac;
    }
    return PcmAudio(samples: out, sampleRate: targetRate);
  }

  /// Multiplies amplitude by [gain], clipping to [-1, 1].
  PcmAudio withGain(double gain) {
    final out = Float32List(samples.length);
    for (var i = 0; i < samples.length; i++) {
      out[i] = (samples[i] * gain).clamp(-1.0, 1.0);
    }
    return PcmAudio(samples: out, sampleRate: sampleRate);
  }

  /// Peak-normalizes to [targetPeak] (default -1 dBFS ≈ 0.891).
  PcmAudio normalized({double targetPeak = 0.891}) {
    var peak = 0.0;
    for (final s in samples) {
      peak = max(peak, s.abs());
    }
    if (peak < 1e-6) return this;
    return withGain(targetPeak / peak);
  }

  /// Removes leading/trailing samples quieter than [threshold].
  PcmAudio trimSilence({double threshold = 0.005}) {
    var start = 0;
    var end = samples.length;
    while (start < end && samples[start].abs() < threshold) {
      start++;
    }
    while (end > start && samples[end - 1].abs() < threshold) {
      end--;
    }
    return PcmAudio(samples: samples.sublist(start, end), sampleRate: sampleRate);
  }
}

/// Minimal 16-bit PCM WAV encoder/decoder (pure Dart, no native deps).
class WavCodec {
  const WavCodec();

  /// Encodes mono float PCM to a 16-bit WAV byte buffer.
  Uint8List encode(PcmAudio audio) {
    final n = audio.samples.length;
    final dataSize = n * 2;
    final bytes = ByteData(44 + dataSize);

    void writeString(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeString(0, 'RIFF');
    bytes.setUint32(4, 36 + dataSize, Endian.little);
    writeString(8, 'WAVE');
    writeString(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little); // PCM chunk size
    bytes.setUint16(20, 1, Endian.little); // PCM format
    bytes.setUint16(22, 1, Endian.little); // mono
    bytes.setUint32(24, audio.sampleRate, Endian.little);
    bytes.setUint32(28, audio.sampleRate * 2, Endian.little); // byte rate
    bytes.setUint16(32, 2, Endian.little); // block align
    bytes.setUint16(34, 16, Endian.little); // bits per sample
    writeString(36, 'data');
    bytes.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < n; i++) {
      final v = (audio.samples[i].clamp(-1.0, 1.0) * 32767).round();
      bytes.setInt16(44 + i * 2, v, Endian.little);
    }
    return bytes.buffer.asUint8List();
  }

  /// Decodes a 16-bit PCM WAV file (mono or stereo; stereo is downmixed).
  PcmAudio decode(Uint8List wav) {
    final bytes = ByteData.sublistView(wav);
    if (wav.length < 44 ||
        String.fromCharCodes(wav.sublist(0, 4)) != 'RIFF' ||
        String.fromCharCodes(wav.sublist(8, 12)) != 'WAVE') {
      throw const FormatException('Not a WAV file');
    }

    int? sampleRate;
    int channels = 1;
    int bitsPerSample = 16;
    Float32List? samples;

    // Walk chunks; layouts with extra chunks (LIST, fact) are common.
    var offset = 12;
    while (offset + 8 <= wav.length) {
      final id = String.fromCharCodes(wav.sublist(offset, offset + 4));
      final size = bytes.getUint32(offset + 4, Endian.little);
      final body = offset + 8;
      if (id == 'fmt ') {
        channels = bytes.getUint16(body + 2, Endian.little);
        sampleRate = bytes.getUint32(body + 4, Endian.little);
        bitsPerSample = bytes.getUint16(body + 14, Endian.little);
      } else if (id == 'data') {
        if (sampleRate == null) break;
        final count = size ~/ (bitsPerSample ~/ 8) ~/ channels;
        final out = Float32List(count);
        for (var i = 0; i < count; i++) {
          var acc = 0.0;
          for (var c = 0; c < channels; c++) {
            final pos = body + (i * channels + c) * (bitsPerSample ~/ 8);
            if (bitsPerSample == 16) {
              acc += bytes.getInt16(pos, Endian.little) / 32768.0;
            } else if (bitsPerSample == 8) {
              acc += (bytes.getUint8(pos) - 128) / 128.0;
            } else if (bitsPerSample == 32) {
              acc += bytes.getFloat32(pos, Endian.little);
            }
          }
          out[i] = acc / channels;
        }
        samples = out;
      }
      offset = body + size + (size.isOdd ? 1 : 0);
    }

    if (sampleRate == null || samples == null) {
      throw const FormatException('WAV missing fmt/data chunk');
    }
    return PcmAudio(samples: samples, sampleRate: sampleRate);
  }
}
