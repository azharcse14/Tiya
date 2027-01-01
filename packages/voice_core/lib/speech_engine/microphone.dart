import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'speech_engine.dart';

/// Source of 16 kHz mono PCM16, little endian.
abstract interface class Microphone {
  /// Throws [MicDenied] without permission. The stream closes on [stop], and
  /// by itself when a call comes in or the headset is unplugged.
  Future<Stream<Uint8List>> start();
  Future<void> stop();
}

class DeviceMicrophone implements Microphone {
  final _recorder = AudioRecorder();
  StreamSubscription<RecordState>? _states;

  @override
  Future<Stream<Uint8List>> start() async {
    if (!await _recorder.hasPermission()) throw const MicDenied();
    final audio = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        androidConfig: AndroidRecordConfig(
          audioSource: AndroidAudioSource.voiceRecognition,
        ),
      ),
    );
    // Calls and lost devices pause the recorder; the turn just ends there.
    _states = _recorder.onStateChanged().listen((state) {
      if (state == RecordState.pause) stop();
    });
    return audio;
  }

  @override
  Future<void> stop() async {
    await _states?.cancel();
    _states = null;
    await _recorder.stop();
  }
}
