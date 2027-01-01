# Decisions

What is left to do, and what the owner must test on real phones, is in [TODO.md](TODO.md).

Checked on 2027-01-01 against package source, native headers and the Hugging Face API. "Measured" means it was run here; everything else was read from source or docs.

## VERIFY results

### 1. LLM packages and Flutter version (spec §1)

| Package | Version | Needs |
|---|---|---|
| `flutter_edge_ai` | 2.9.6 | Flutter ≥ 3.47, Dart ≥ 3.13 |
| `flutter_edge_ai_litertlm` | 1.25.2 | Flutter ≥ 3.47, Dart ≥ 3.12, core ≥ 2.9.4 < 2.10 |

- The project uses Flutter 3.50.2 / Dart 3.14.2. Both packages are MIT. Upgrade them together.
- `flutter_gemma` is marked discontinued on pub.dev, replaced by `flutter_edge_ai`.
- Android: minSdk 30, arm64-v8a only. iOS: 15.0+, so our 16.0 is fine. The iOS Simulator is CPU only.

### 2. TinyASR plugin (spec §1): rejected, use the fallback

`govindtank/tinyasr_flutter` at `5641b0c`: the license file is Apache-2.0, but the plugin is not usable.

- The package is named `tinyasr_offline`; the repository, podspec and plugin classes say `tinyasr_flutter`.
- `pubspec.yaml` declares an Android plugin class, but the repo has no Android plugin class and no `android/build.gradle`.
- `tinyasr_session_new` is called with 6 arguments. The current C API takes 7 (`clock` is missing), so the arguments would be misread.
- It has no background isolate, and no prebuilt libraries.

`vahid75hj/tinyasr_flutter` (the `tinyasr_flutter` on pub.dev) is GPL-3.0 and stays excluded.

**Decision:** own FFI binding over `dkaraush/tinyasr` (Apache-2.0), pinned to `82df8aaa266baacd80f54f80459028dd24e55b31`, API version 10. Built in M3.

Measured, to make sure the fallback works:

- `--features c-api` builds for `aarch64-linux-android` (1.3 MB `.so`, 16 KB page aligned with NDK 28.2) and `aarch64-apple-ios` (static library). The crate has no dependencies.
- On macOS, a live `en` session returned partials and committed words with start and end times, with a correct transcript of one synthetic clip (5.7 s of audio in 1.1 s).

API facts for M3:

- Input is mono float32 in [-1, 1] at 16 kHz, so PCM16 samples are divided by 32768.
- `push` / `finish` return JSON events: `commit` (final words), `partial`, `eou` (end-of-turn probability) and, only with the optional paragraph model, `replace`.
- Returned strings are valid only until the next call on that object, so copy them at once. Objects are not thread-safe: keep each one on a single isolate.

### 3. LLM call shape (spec §3)

The sample in the spec matches 2.9.6. Additions:

- `openChat` takes `systemInstruction`, `temperature`, `topK`, `topP`, `maxOutputTokens`, `enableThinking` (default `false`) and `responseFormat`.
- Send with `chat.addQueryChunk(Message.text(text: ..., isUser: true))`, then read `chat.generateChatResponseAsync()`. It yields `TextResponse`, `ThinkingResponse` and function-call types; use only `TextResponse`.
- Cancel with `chat.stopGeneration()`. `chat.contextTokens()` gives the context use, or null.
- `createChat` / `createSession` are deprecated; do not use them.
- Model types: `ModelType.qwen3` (Qwen3-0.6B), `ModelType.qwen` (Qwen2.5), `ModelType.gemma4`.
- Qwen3 thinking: with `enableThinking: false` the package appends ` /no_think` itself. Still strip `<think>` as the spec says.
- `ResponseFormat.jsonSchema` may enforce the feedback JSON (§6.2). Used in M5, after `model.refusalFor(format)`.

### 4. Model files (spec §4)

None of these needs a login (`gated: false`, anonymous requests return 200). All are Apache-2.0 on Hugging Face.

| id | File | Commit | Bytes | SHA-256 |
|---|---|---|---|---|
| asr-en | `models/en-ru-uk.tzf.gz` | `688bb321efd4609a4ff1378647faba0a6ce4e48e` | 33400935 | `5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53` |
| vad | `models/silero_vad.onnx.gz` | `688bb321efd4609a4ff1378647faba0a6ce4e48e` | 1936861 | `4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13` |
| llm-light | `Qwen3-0.6B.litertlm` | `8d42ab5f1db14cad987fac57aeb17d070f9e180d` | 613722264 | `c5f39b4191926786c3e6668b62af4d6eb15248dfc7a5348252a9b406f33f2108` |
| llm-mid | `Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm` | `60257f9f1d00ca1f24cc5ce3b829b4139be1ca2b` | 1597922856 | `c4a9b7289365ab80fe599b844b77ad253eb3c53fb0e5d963d699146a6f01255e` |
| llm-best | `gemma-4-E2B-it.litertlm` | `b3ca0d2f076785a8f4b2219ddbd2bdb99954eae1` | 2588147712 | `181938105e0eefd105961417e8da75903eacda102c4fce9ce90f50b97139a63c` |

- **asr-en:** four packs contain English. TinyASR's own `models.json` assigns `en` to `en-ru-uk`, so that one is used. It unpacks to 38257705 bytes. ASR and VAD downloads were hash-checked here.
- **llm-best:** pinned to the commit in the `flutter_edge_ai_litertlm` 1.25.2 catalog. The repo's `main` now has a different 2481831936-byte file that the package does not list.
- **llm-light RAM risk:** the model card reports about 2.7 GB peak memory on CPU for this file, so the 4 GB minimum may be too low. The 345 MB INT4 build was tried in M4 and rejected for its answers. A real 4 GB phone has not been tried.

### 5. Package installer (spec §4, download behaviour)

| Question | Answer |
|---|---|
| Checks hashes? | No. It checks size only; its source says SHA-256 is "carried but not yet checked". |
| Resumes? | Yes, by HTTP range, while the server's ETag is unchanged. |
| Survives app kill? | By design: it runs on `background_downloader` and re-attaches to a running task. Not tested here. |
| Wi-Fi only? | No. `requiresWiFi: false` is hard-coded. |

**Decision:** it fails on hashes and Wi-Fi only, so ModelManager downloads every model (ASR, VAD and LLM) through one path: resume, SHA-256, gunzip where needed, atomic rename. LLM files are then registered with `fromFile`. The package never deletes a `fromFile` model, so ModelManager must. Built in M2.

Hugging Face answers a range request with 206 (measured), so resume is possible.

## Deviations from the spec

1. `ReplyEngine.startChat` has nullable `temperature`, `topK` and `topP`. The spec's non-null optional parameters do not compile without defaults, and null lets each model use its own sampling.
2. Withdrawn in M2: the `extended-virtual-addressing` entitlement.
3. The Android manifest declares the `TTS_SERVICE` query, which `flutter_tts` needs on Android 11+.
4. The previous contents of this repository (an animated-path demo and its web and desktop folders) were removed. They remain in git history.
5. `assets/models.json`, `tools/gen_manifest.dart` and `assets/scenes.json` are not in M0. They arrive with the milestones that read them (M1 and M2).

## Open risk: filler count (spec §6.3)

Measured with one synthetic clip: of "Um, I worked, uh, in a bank, you know, and, um, it was like, uh, very good", both "um" were dropped and both "uh" came back as "ah". The filler count will therefore be too low. Since M5 "ah" counts as "uh" and the number is called approximate. It still needs a check with real voices.

The same output had stray punctuation (`«`, `»`, `…`), so strip punctuation before matching words.

## M0 check results

- `flutter analyze` is clean and the boot test passes.
- Android debug APK builds: `com.tiya.app`, minSdk 30, arm64-v8a only. Not launched on a device or emulator.
- iOS debug builds for device (unsigned) and simulator. The first simulator build was launched and shows the placeholder screen.
- Warnings to watch on Flutter upgrades: `flutter_tts` has no Swift Package Manager support, which is why a Podfile exists. Plugins that still apply the Kotlin Gradle plugin: flutter_tts.

## M1: full UI on fake engines

- `lib/app/providers.dart` is the only place that picks the engines. In M1 they were all fakes from `voice_core/fakes/fakes.dart`; since M4 only the tests use those.
- Scenes have an extra `titleEn` field, because English is the second UI language.
- The UI starts in Bangla whatever the phone's language is. The user can change it in Settings.
- The sentence splitter, reasoning and markdown removal, and the conversation state machine are real code, tested, and stay when the fakes go.
- Checked by running: the main screens on the Android emulator in light and dark mode, and the setup screen on the iOS simulator. Screen readers were not tried by hand (M6).

## M2: model manager and setup

- **Downloader:** `background_downloader`, the one the LLM package already brings in, in a scope of its own. It keeps going in the background and has a real Wi-Fi only mode.
- **64 MB chunks:** measured on Android, that downloader starts a file from zero after the process is killed, and leaves its temporary file behind. So files are fetched in chunks with HTTP ranges, and only missing chunks are fetched again. Stray temporary files are removed.
- **Installed means verified:** the final file name appears only after the SHA-256 matched. The name contains the start of the hash, so a new model version is a new file.
- **Import** recognises a file by its exact size, then checks the hash like a download.
- The voice detector is hidden and travels with the English voice. Setup opens at start until speech and one LLM are installed.
- `Failed` carries a `ModelFailure` value instead of text, so that the UI can translate it.
- `tools/gen_manifest.dart` writes `assets/models.json`. Every model is pinned to a commit. `mirrorUrl` is supported, but there are no mirrors yet.
- Registering LLM files with the LLM package (`fromFile`) came with the engine in M4.
- **Entitlement removed:** `extended-virtual-addressing` needs a paid Apple account, so an iPhone build with a free team would fail to sign. Apple's table does not list `increased-memory-limit`. If Xcode refuses it, remove it from `Runner.entitlements` too; Gemma 4 may then not fit in memory.

### Checked by running

| Check | Android emulator | iOS simulator |
|---|---|---|
| Download, join, hash, unpack | yes, including Qwen3 0.6B (614 MB) | yes, 2 MB file in 2 chunks |
| Wrong hash refused, nothing kept | unit test | yes |
| Process killed at 35%, continues at 33% by itself | yes | not tested |
| Wi-Fi only waits on mobile data, then continues | yes | not tested |
| Import of a wrong and a right file | yes | not tested |

### Open risk: download speed on iOS

Measured on the simulator: the same Hugging Face file came at about 9 MB/s over a plain connection, but at 0.1 to 0.8 MB/s through the iOS background session (over QUIC). GitHub files were fast through the same session. The owner must time a model download on a real iPhone. If it is slow there too, write another `Fetcher` for iOS that downloads in the foreground; nothing else has to change.

## M3: speech engine and shadowing mode

- **Correction:** until M3 this file had the commits of TinyASR and of the rejected plugin swapped. TinyASR is pinned to `82df8aaa266baacd80f54f80459028dd24e55b31`; section 2 above is now right.
- **Source is copied** to `packages/voice_core/native/tinyasr` (776 KB, Apache-2.0, license included), because the upstream repository is 2 GB. `UPSTREAM.md` there says how to update it.
- **Build:** `packages/voice_core/hook/build.dart` runs cargo during the normal Flutter build, without network. It needs Rust and these targets: `rustup target add aarch64-linux-android aarch64-apple-ios aarch64-apple-ios-sim`. `flutter test` builds it for the Mac as well (Apple silicon only).
- Bindings are written by hand, not with ffigen: the app uses eight functions.
- Recognition runs in its own isolate, on one thread. TinyASR gets a clock, so it does less optional work on a slow phone.
- **End of a turn** (`TurnTracker`, constants to tune): 1.5 s of silence after a finished sentence, 3 s in the middle of one, 8 s when nothing was said.
- A call or an unplugged headset pauses the recorder, which ends the turn and keeps what was heard. Hiding the app turns the mic off.
- `ModelManager` has an extra `fileOf(model)`, because the engine needs the path.
- Without mic permission, a conversation offers typing. Shadowing shows how to allow it.
- **Shadowing:** scenes open it while no LLM is installed; without the English voice they lead to setup. `scenes.json` has five complete sentences per scene (`sentences`), because `usefulPhrases` are often open-ended. Words are matched in order, ignoring case, punctuation and contractions. This shows what was recognised; it does not score pronunciation.
- The recogniser is not told the expected sentence. That would make it hear words that were not said.

### Checked by running

| Check | Android emulator | iOS simulator |
|---|---|---|
| Synthetic voice played from a file at normal speed: live text, final words with times | yes | yes |
| Delay behind real time | about 0.1 s | about 0.1 s |
| Shadowing marks all words | yes | yes |
| Real mic turns on, ends after 8 s of silence, goes off when the app is hidden | yes | not tested |
| Permission denied | yes | not tested |
| Shadowing opens with Wi-Fi and mobile data off | yes | not tested |

The emulators run at the speed of the Mac, so the delay says nothing about a phone. Nobody has spoken into the real microphone yet. The iPhone build contains the library, but was not run on an iPhone.

## M4: replies and voice

- **Model file for `llm-light`:** the original 614 MB file stays. `flutter_edge_ai_litertlm` 1.25.2 withholds it in its catalog and offers a 345 MB INT4 build instead. Both were compared here with the same prompts: the INT4 build often copied the user or wrote instructions instead of answers. The original ran on the Android emulator and the iOS simulator.
- **Prompt (deviation from §6.1):** with the prompt in the spec, Qwen3 0.6B repeated the user's sentences as its own. The new prompt explains who is who and says that the greeting is over. Over 54 replies, those with a repeated sentence fell from 13 (a version that quoted the opening line) to 7. A repetition penalty of 1.1 or 1.2 did not lower the number, so none is set.
- **Copies are dropped:** `VoiceSession` leaves out a sentence of four or more words that either side already said, unless nothing else comes.
- **History (deviation from §6.1):** the chat keeps all turns instead of the last 6. A scene has 8 short turns in a window of 2048 tokens, and dropping turns would make the model read everything again. If the window does fill up, the package drops the oldest turns itself; there is no recap.
- **Loading:** the model loads while the opening line is spoken, and stays loaded between scenes. With several LLMs installed the largest one is used.
- The GPU is tried first, then the CPU. That is the package's own order.
- A model that cannot start shows a message that suggests a smaller one.
- **Voice:** the phone's own voices through `flutter_tts`. Settings lists only accents that the phone has. Without an English voice, captions are always on.
- **No echo loop:** the mic is only on in the listening state, and `SpeechOutput.stop` returns after the sound has stopped. The test checks that the mic is never on while a sentence is spoken.
- `record` and `flutter_tts` set the iOS category themselves. `audio_session` came in M6.

### Checked by running

`integration_test/scene_test.dart`: 8 turns with the real recogniser, Qwen3 0.6B and the system voice. The mic is replaced by recordings of a synthetic voice.

| Check | Android emulator | iOS simulator |
|---|---|---|
| 8 turns to the closing line, no overlap of mic and voice | yes | yes |
| Cutting off a reply and a sentence, then going on | yes | yes |
| Model load | 7 to 13 s (CPU) | 6 s (GPU) |
| First text of the first reply | 5 to 14 s | 1 to 1.5 s |
| First text of later replies | 1 to 2.6 s | 0.2 to 0.5 s |
| Memory of the whole app (debug build) | 2.0 GB | not measured |
| App without fakes: download, network off, typed conversation | yes | not tested |

The last prompt change and the dropping of copies were run only on Android afterwards. Times on a Mac say little about a phone. Qwen2.5 1.5B and Gemma 4 E2B have not been run.

## M5: feedback, metrics, progress

- **Prompt and answer (deviation from §6.2):** the answer is only `{"corrected": ...}`, without `ok` and `reason`. Measured with Qwen3 0.6B on the iOS simulator:
  - With the prompt in the spec, `ok` was `true` for all 10 sentences, also where the model had corrected them, and every reason was "under 12 words, simple English", copied from the prompt.
  - With examples in the prompt, `ok` was still `true` for 7 of 10 wrong sentences. Without that field, 8 of the 10 were shown and corrected.
  - The reasons were often false ("Taller is a noun", "Since is a verb"). A learner would believe them, so there are none. The app marks the changed words instead.
  - With the final prompt, 11 of 14 wrong sentences were corrected, one only in part ("I have been working here since two years"), and 8 of 12 right ones left alone. The changes to the other 4 were correct English too, but not needed. One example in the prompt resembles two of the test sentences, so the real rate may be lower.
  - A larger model may give good reasons. That has not been tried.
- A sentence counts as correct when the answer has the same words, whatever the punctuation and case.
- **JSON is enforced** by the package with Qwen3 0.6B on both platforms below. The other models were not tried. If a phone refuses, the app asks without it. The answer is checked in both cases.
- Every sentence gets a fresh chat, so one answer cannot influence the next. A turn with several sentences is split.
- The review pauses while the app is hidden and stops when a new scene starts. Leaving the screen ends it; there is no list of old sessions to come back to.
- Ending a scene with "End" saves it. Going back does not.
- **Metrics:** typed turns count only for different words and useful phrases. "you know" and "like" count when a comma or a pause of 0.3 s sets them apart.
- **Streak:** days in the phone's time zone. A streak that ended yesterday still counts, because today is not over. Shadowing does not count.
- **Database (deviation from §7):** `Turn` has no `createdAt`, because nothing reads it; the order is the id. `Correction` has no `reason`. Settings are one row. Deleted text is overwritten (`secure_delete`).
- "Delete my data" also resets the settings, with the app language. Models stay.
- **Backup:** the models are excluded from the phone's own cloud backup; the database with the conversations is not, so that progress survives a new phone.

### Checked by running

`integration_test/scene_test.dart` now goes on to the feedback; `integration_test/correction_test.dart` checks the JSON alone.

| Check | Android emulator | iOS simulator |
|---|---|---|
| 8 turns, then feedback to the end | yes | yes |
| JSON enforced | yes (CPU) | yes |
| Time to check 8 sentences | 27 s | 13 s |
| First text of the first reply, for comparison with M4 | 20.6 s, on a freshly created emulator | 1 to 1.5 s |
| App without fakes: settings are still there after a restart | yes | not tested |

The recordings contain no mistakes, so these runs produced no correction cards. Those were seen only in widget tests, with a fake model.

## M6: accessibility, errors, release

- **Calls and headphones while Tiya speaks:** `flutter_tts` takes the Android audio focus but ignores its loss, so she would have talked through a call. Now the app holds the focus through `audio_session`. A lost focus or unplugged headphones end the whole turn, so the next sentence does not follow. She does not go on by herself afterwards. A notification sound does not stop her.
- **Cloud backup:** conversations stay in the phone's own backup (owner's decision), so that progress survives a new phone.
- **Screen readers:** English text is marked as English. Download and cancel buttons name their model. `test/accessibility_test.dart` checks labels, tap sizes and contrast on the main screens in light and dark, and that nothing moves with reduced motion.
- **App icon:** drawn from the parrot in the app by `tools/app_icon.dart`.
- **Signing:** `android/key.properties` if it exists, otherwise the debug key. No key was created, because only the owner should have it.

### Checked by running

| Check | Result |
|---|---|
| Android release build | 52 MB APK, runs on the emulator |
| iOS release build | 58 MB, unsigned, not run: a simulator cannot run it |
| Release app on Android: download both models, turn the network off, typed scene, corrections, phrasebook | yes |
| Conversation text in the log of that release app | none found; the log was searched for parts of the sentences of both sides |
| Incoming call while Tiya speaks, Android | she stops at once and stays silent after the call |
| Unplugged headphones, calls on iOS, TalkBack and VoiceOver | not tested |
