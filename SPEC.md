# Tiya (টিয়া): Build Spec

Flutter app (Android and iOS) for Bangla speakers to practise spoken English. The user picks a scene, talks to a character played by a local LLM, hears spoken replies, and gets feedback at the end. Everything runs on device.

## 0. Rules for the coding agent
1. Work milestone by milestone (section 10). Commit after each passes.
2. Items marked VERIFY are unconfirmed. Read the package's current docs/source first. Never invent an API.
3. No backend, login, analytics, or ads. Network is used only to download models.
4. Numbers such as words per minute are computed in Dart, never by the LLM.
5. Record deviations in `DECISIONS.md`.
6. Real-device testing is required for speech, LLM, and echo behaviour. List what the owner must test.

## 1. Stack
- Current stable Flutter, Dart 3, Riverpod, go_router, Drift
- Android minSdk 30 and arm64-v8a only; iOS 16+
- LLM: `flutter_edge_ai` with `flutter_edge_ai_litertlm`. Do NOT use `flutter_gemma`: it is discontinued and replaced by these. VERIFY versions and the Flutter version they need. Docs: https://flutteredge.ai/docs
- ASR: TinyASR (Apache 2.0)
  - Plugin: https://github.com/govindtank/tinyasr_flutter. VERIFY license file, API, and build steps.
  - Do NOT use `vahid75hj/tinyasr_flutter` in a closed-source app: it is GPL-3.0.
  - Fallback: own FFI plugin over https://github.com/dkaraush/tinyasr (`--features c-api`, `include/tinyasr.h`, ffigen), with inference in a background isolate.
- `record` for PCM streaming, `flutter_tts`, `audio_session`
- App id: `com.tiya.app`

## 2. Structure
```
lib/app/            router, theme, DI
lib/features/       setup, scenes, conversation, feedback, progress, settings
packages/voice_core/  reusable, no dependency on lib/
  model_manager/  speech_engine/  reply_engine/  voice_session/  speech_output/
assets/models.json
assets/scenes.json
```

## 3. Core contracts
```dart
sealed class SpeechEvent {}
class SpeechPartial extends SpeechEvent { SpeechPartial(this.text); final String text; }
class SpeechFinal extends SpeechEvent {
  SpeechFinal(this.text, this.words);
  final String text;
  final List<WordTiming> words;
}
class WordTiming {
  WordTiming(this.word, this.start, this.end);
  final String word; final Duration start; final Duration end;
}

abstract interface class SpeechEngine {
  Future<void> load({required String modelPath, required String vadPath, required String language});
  Stream<SpeechEvent> listen();
  Future<void> stop();
  Future<void> dispose();
}

abstract interface class ReplyEngine {
  Future<void> load(String modelId);
  Future<void> startChat({required String system, double temperature, int topK, double topP});
  Stream<String> send(String userText);
  Future<void> cancel();
  Future<void> dispose();
}

abstract interface class SpeechOutput {
  Future<void> speak(String sentence);
  Future<void> stop();
}

abstract interface class ModelManager {
  List<ModelSpec> get catalog;
  Stream<ModelState> watch(String id);
  Future<ModelSpec?> recommend();
  Future<void> download(String id, {bool wifiOnly = true});
  Future<void> cancel(String id);
  Future<void> delete(String id);
  Future<void> importFile(String id, String path);
}
```
`ModelState` is sealed: NotInstalled, Downloading(received, total), Verifying, Installed, Failed(reason).

VoiceSession: `idle -> listening -> thinking -> speaking -> idle`, plus `error`.

### Engine notes
- Audio: 16 kHz, mono. Convert PCM16 to the format the plugin expects.
- TinyASR takes one language per recognition. Use `en`.
- **The mic is off while Tiya speaks.** v1 is tap to talk; no barge-in. Tapping the mic during speech stops TTS, then listens.
- Split streamed LLM text into sentences and queue each to TTS, so speech starts before the full reply is ready.
- LLM package shape (VERIFY against the installed version):
```dart
await FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()]);
await FlutterEdgeAi.installModel(
  modelType: ModelType.gemma4, fileType: ModelFileType.litertlm,
).fromNetwork(url).install();
final model = await FlutterEdgeAi.getActiveModel(maxTokens: 2048);
final chat = await model.openChat();
```
- Release Android manifest needs INTERNET and RECORD_AUDIO.
- iOS needs the microphone description and the increased memory limit entitlement.

## 4. Models
`assets/models.json`:
```json
{
  "schema": 1,
  "models": [{
    "id": "asr-en", "type": "asr", "title": "English voice",
    "url": "https://huggingface.co/<repo>/resolve/<commit>/<path>",
    "mirrorUrl": null, "compressed": "gzip",
    "sizeBytes": 0, "sha256": "", "minRamGB": 3, "license": "Apache-2.0"
  }]
}
```

| id | Hugging Face repo | File | Approx. size | Min RAM |
|---|---|---|---|---|
| asr-en | TelegramMessenger/TinyASR | Pack containing `en` in `models/`, `.tzf.gz` (VERIFY name) | 32 MiB | 3 GB |
| vad | TelegramMessenger/TinyASR | `models/silero_vad.onnx.gz` | small | 3 GB |
| llm-light | litert-community/Qwen3-0.6B | `Qwen3-0.6B.litertlm` (strip or disable thinking) | 586 MB | 4 GB |
| llm-mid | litert-community/Qwen2.5-1.5B-Instruct | q8 `.litertlm` with ekv4096 (VERIFY name) | 1.6 GB | 6 GB |
| llm-best | litert-community/gemma-4-E2B-it-litert-lm | `gemma-4-E2B-it.litertlm` | 2.6 GB | 8 GB |

RAM limits are starting guesses; keep them in the manifest.

Write `tools/gen_manifest.dart` (developer only): read the Hugging Face API tree, pin the commit, fill size and SHA-256 from LFS metadata, and fail if a file needs login. Never ship a token.

### Download behaviour
1. Show name, size, free space, and license; start only after the user agrees. Wi-Fi only is the default.
2. LLM files: use the package's own installer, wrapped by ModelManager. VERIFY whether it checks hashes, resumes, and survives app kill. If it cannot, download the file yourself and install from file.
3. ASR and VAD: own downloader with resume, SHA-256 check, gunzip, atomic rename.
4. Check free space: 1.2x file size, plus the unpacked size for gzip.
5. Download ASR first. Until an LLM is ready, offer **Shadowing mode**: show a sentence, the user reads it, and words are matched against the transcript.
6. Exclude models from cloud backup. On failure try `mirrorUrl`, then retry or file import.

## 5. Scenes
`assets/scenes.json`, 8 scenes: job interview, restaurant, visa interview, doctor visit, airport, shopping, phone call to a client, small talk.
```json
{
  "id": "job_interview",
  "titleBn": "চাকরির ইন্টারভিউ",
  "level": "B1",
  "character": "Sarah, a friendly hiring manager",
  "goal": "The user introduces themselves and describes one past project.",
  "opening": "Hi, thanks for coming in. Could you tell me a little about yourself?",
  "maxTurns": 8,
  "usefulPhrases": ["I have experience in...", "I was responsible for..."]
}
```
The opening line is played from the file, so the first turn has no LLM wait.

## 6. LLM behaviour

### 6.1 Conversation prompt
```
You are {character}. Scene goal: {goal}
Speak simple English at {level} level.
Reply in 1 or 2 short sentences, then ask one question.
Stay in character. Do not correct the user's English.
No lists, emojis, or stage directions.
```
- Temperature 0.7. Strip `<think>` blocks, markdown, and emojis before display and TTS.
- Keep the system prompt plus the last 6 turns. If the context limit is near, start a new chat with a short recap.
- After `maxTurns`, the character closes politely with a fixed line.

### 6.2 Feedback (after the scene, in a separate chat)
Send user sentences one at a time, at most 8, skipping those under 4 words:
```
Correct this spoken English sentence. Ignore punctuation and capital letters.
Return only JSON: {"ok":true|false,"corrected":string,"reason":"under 12 words, simple English"}
If the sentence is acceptable, set ok to true and repeat it unchanged.
```
Temperature 0.1. Skip a sentence if its JSON is invalid after one retry. Label the section `AI-এর পরামর্শ, ভুল হতে পারে` and show the original above each correction.

### 6.3 Metrics (Dart only)
- Words per minute = words / (last word end - first word start), per turn of at least 5 words, averaged by duration.
- Long pauses: gaps over 1.0 s between words.
- Filler count: um, uh, you know, like (only when repeated or between pauses).
- Distinct words used, and useful phrases used.

Do not claim to score pronunciation; the transcript cannot measure it.

## 7. Data
```
Session(id, sceneId, startedAt, endedAt, wpm, pauses, fillers, distinctWords)
Turn(id, sessionId, role, text, createdAt)
Correction(id, turnId, original, corrected, reason, saved)
```
Do not store audio. Never log conversation text in release builds.

## 8. Screens
1. **Setup:** device check, recommended model, others below, button `এখন নয়`.
2. **Scenes:** cards with Bangla title and level.
3. **Conversation:** animated parrot with idle, listening, thinking, and speaking states; captions toggle; mic; hint button showing useful phrases; end button.
4. **Feedback:** metrics, corrections, save to phrasebook, practise again.
5. **Progress:** streak, WPM chart, phrasebook.
6. **Settings:** models, TTS voice and speed, import model, delete data.

The parrot must be an original design drawn in code (CustomPainter). Do not copy any existing mascot. UI language is Bangla with English as second, using ARB files. Support screen readers, text scaling, reduced motion, and dark mode.

Handle: mic denied (offer typing), no English TTS voice (captions only), phone calls, headphones unplugged, app in background (stop mic and generation), load failure (suggest a smaller model), silence.

## 9. Tests
Use fakes for all engines. Unit test: sentence splitter, think-tag stripping, metrics, JSON parsing, history trimming, download verification, state machine. Widget test the conversation screen in every state.

| Case | Expected |
|---|---|
| Stream "Hello there. How are" + " you?" | Two TTS sentences, in order |
| Mic tapped while speaking | TTS stops, then listening starts |
| 20 words over 10 s | 120 WPM |
| Reply contains `<think>` text | Not shown, not spoken |
| LLM missing | Shadowing mode offered |

## 10. Milestones
| # | Build | Accept when |
|---|---|---|
| M0 | Project, voice_core, VERIFY items resolved | `flutter analyze` is clean; debug builds on both platforms |
| M1 | Full UI with fake engines | A complete scene can be played with fakes |
| M2 | ModelManager and setup | Resume works; wrong hash is rejected |
| M3 | SpeechEngine and shadowing mode | Live English text with word timings on both platforms, offline |
| M4 | ReplyEngine and TTS | 8-turn scene with no echo loop, on both platforms |
| M5 | Feedback, metrics, progress | Test table passes |
| M6 | Accessibility, errors, release builds | Full offline flow on one Android phone and one iPhone |

Out of scope for v1: barge-in, pronunciation scoring, accounts, web, desktop.
