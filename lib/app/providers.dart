import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voice_core/fakes/fakes.dart';
import 'package:voice_core/voice_core.dart';

import 'model_storage.dart';

/// Opened in `main` before the first frame; tests override it with a fake.
final modelManagerProvider = Provider<ModelManager>(
  (_) => throw UnimplementedError(),
);

// Fakes until M3 (speech) and M4 (replies, TTS).
final speechEngineProvider = Provider<SpeechEngine>((_) => FakeSpeechEngine());
final replyEngineProvider = Provider<ReplyEngine>((_) => FakeReplyEngine());
final speechOutputProvider = Provider<SpeechOutput>((_) => FakeSpeechOutput());

final deviceInfoProvider = FutureProvider.autoDispose<DeviceInfo>(
  (_) => readDeviceInfo(),
);
final voicesProvider = Provider((_) => const ['US', 'UK', 'India']);

final modelStateProvider = StreamProvider.family<ModelState, String>(
  (ref, id) => ref.watch(modelManagerProvider).watch(id),
);

/// The voice detector is useless alone, so it travels with the English voice
/// and is never shown by itself.
List<ModelSpec> withCompanions(ModelSpec model, List<ModelSpec> catalog) => [
  model,
  if (model.kind == ModelKind.asr)
    ...catalog.where((m) => m.kind == ModelKind.vad),
];

/// True when speech and at least one LLM are installed.
Future<bool> isSetUp(ModelManager manager) async {
  final installed = <ModelKind>{
    for (final m in manager.catalog)
      if (await manager.watch(m.id).first is Installed) m.kind,
  };
  return installed.containsAll(ModelKind.values);
}

/// Decides the first screen; set in `main`.
final startsSetUpProvider = Provider((_) => false);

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
