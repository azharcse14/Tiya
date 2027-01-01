import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voice_core/voice_core.dart';

import 'model_storage.dart';

/// Opened in `main` before the first frame; tests override it with a fake.
final modelManagerProvider = Provider<ModelManager>(
  (_) => throw UnimplementedError(),
);

/// Loads as soon as its models are installed. Until then listening fails.
final speechEngineProvider = Provider<SpeechEngine>((ref) {
  final engine = TinyAsrEngine();
  ref.onDispose(engine.dispose);
  if (ref.watch(installedProvider(ModelKind.asr)) &&
      ref.watch(installedProvider(ModelKind.vad))) {
    final manager = ref.watch(modelManagerProvider);
    String path(ModelKind kind) =>
        manager.fileOf(manager.catalog.firstWhere((m) => m.kind == kind)).path;
    engine
        .load(
          modelPath: path(ModelKind.asr),
          vadPath: path(ModelKind.vad),
          language: 'en',
        )
        .ignore(); // `listen` reports it.
  }
  return engine;
});

/// Stays loaded between scenes. The conversation screen picks the model.
final replyEngineProvider = Provider<ReplyEngine>((ref) {
  final manager = ref.watch(modelManagerProvider);
  final engine = LiteRtReplyEngine(
    (id) => manager.fileOf(manager.catalog.firstWhere((m) => m.id == id)).path,
  );
  ref.onDispose(engine.dispose);
  return engine;
});

/// The largest installed LLM, or null.
final replyModelProvider = Provider<String?>((ref) {
  final installed = [
    for (final m in ref.watch(modelManagerProvider).catalog)
      if (m.kind == ModelKind.llm &&
          ref.watch(modelStateProvider(m.id)).value is Installed)
        m,
  ]..sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
  return installed.firstOrNull?.id;
});

final speechOutputProvider = Provider<SpeechOutput>(
  (ref) => SystemSpeechOutput(() {
    final settings = ref.read(settingsProvider);
    return (language: accents[settings.voice]!, speed: settings.speed);
  }),
);

const accents = {'US': 'en-US', 'UK': 'en-GB', 'India': 'en-IN'};

final deviceInfoProvider = FutureProvider.autoDispose<DeviceInfo>(
  (_) => readDeviceInfo(),
);

/// The accents that this phone has a voice for.
final voicesProvider = FutureProvider<List<String>>((ref) async {
  final output = ref.watch(speechOutputProvider);
  if (output is! SystemSpeechOutput) return accents.keys.toList();
  final found = await output.available(accents.values.toList());
  return [
    for (final MapEntry(:key, :value) in accents.entries)
      if (found.contains(value)) key,
  ];
});

final modelStateProvider = StreamProvider.family<ModelState, String>(
  (ref, id) => ref.watch(modelManagerProvider).watch(id),
);

/// True when any model of this kind is ready to use.
final installedProvider = Provider.family<bool, ModelKind>(
  (ref, kind) => ref
      .watch(modelManagerProvider)
      .catalog
      .where((m) => m.kind == kind)
      .map((m) => ref.watch(modelStateProvider(m.id)).value)
      .any((state) => state is Installed),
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
