import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voice_core/fakes/fakes.dart';
import 'package:voice_core/voice_core.dart';

// Fakes until M2 (models), M3 (speech) and M4 (replies, TTS).
final modelManagerProvider = Provider<ModelManager>((_) => FakeModelManager());
final speechEngineProvider = Provider<SpeechEngine>((_) => FakeSpeechEngine());
final replyEngineProvider = Provider<ReplyEngine>((_) => FakeReplyEngine());
final speechOutputProvider = Provider<SpeechOutput>((_) => FakeSpeechOutput());

typedef DeviceInfo = ({int ramGB, int freeGB});
final deviceInfoProvider = FutureProvider<DeviceInfo>(
  (_) async => (ramGB: 6, freeGB: 42),
);
final voicesProvider = Provider((_) => const ['US', 'UK', 'India']);

final modelStateProvider = StreamProvider.family<ModelState, String>(
  (ref, id) => ref.watch(modelManagerProvider).watch(id),
);
final recommendedModelProvider = FutureProvider(
  (ref) => ref.watch(modelManagerProvider).recommend(),
);

class Settings {
  const Settings({
    this.locale = const Locale('bn'),
    this.captions = true,
    this.voice = 'US',
    this.speed = 1,
  });
  final Locale locale;
  final bool captions;
  final String voice;
  final double speed;

  Settings copyWith({
    Locale? locale,
    bool? captions,
    String? voice,
    double? speed,
  }) => Settings(
    locale: locale ?? this.locale,
    captions: captions ?? this.captions,
    voice: voice ?? this.voice,
    speed: speed ?? this.speed,
  );
}

/// In memory only; saved with the rest of the data in M5.
class SettingsNotifier extends Notifier<Settings> {
  @override
  Settings build() => const Settings();
  void update(Settings Function(Settings) change) => state = change(state);
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);
