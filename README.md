<p align="center"><img src="docs/media/banner.svg" alt="টিয়া (Tiya): a green parrot on a branch, practising English" width="100%"></p>

<p align="center">
<a href="#run">Run</a> ·
<a href="#ways-to-practise">Ways to practise</a> ·
<a href="#gallery">Gallery</a> ·
<a href="#models">Models</a> ·
<a href="#privacy">Privacy</a> ·
<a href="#how-it-works">How it works</a> ·
<a href="#credits">Credits</a>
</p>

**টিয়া (Tiya)** is an app for Android and iOS that helps Bangla speakers practise spoken English, written in Flutter and Rust. Pick a scene, talk to a parrot who plays the other person, and see what to say better next time. The speech recognition and the AI run on the phone: after one download it works in flight mode.

<p align="center"><img src="docs/media/conversation.webp" alt="A job interview with Tiya: she asks, the user answers, she replies" width="300">&nbsp;&nbsp;<img src="docs/media/feedback.webp" alt="Feedback: two sentences are corrected one after the other" width="300"></p>

The clips were recorded without a network and play faster than real life.

## Run

You need [Flutter](https://flutter.dev) 3.50 or later and [Rust](https://rustup.rs). The speech library is built with the app.

```sh
git clone https://github.com/azharcse14/Tiya.git
cd Tiya
rustup target add aarch64-linux-android aarch64-apple-ios aarch64-apple-ios-sim
flutter pub get
flutter analyze
flutter test && (cd packages/voice_core && flutter test)
flutter run
```

After a change to the tables in `lib/app/database.dart`, run `dart run build_runner build`.

On the first start, the app offers the models that fit your phone.

## Ways to practise

Click one to see it.

<details open>
<summary><b>Conversation</b></summary>
<br>

Eight scenes: job interview, restaurant, visa interview, doctor visit, airport, shopping, phone call to a client and small talk. Tiya speaks her replies and asks the next question. Tap the mic to answer, or type where you cannot speak. A hint button shows useful phrases.

<img src="docs/media/conversation.webp" alt="Answering in a job interview" width="300">

</details>

<details>
<summary><b>Feedback</b></summary>
<br>

After a scene you get words per minute, long pauses, fillers, different words and useful phrases. Then the AI corrects up to 8 of your sentences and marks the words it changed. It is a small model and can be wrong; the app says so.

<img src="docs/media/feedback.webp" alt="Two corrected sentences" width="300">

</details>

<details>
<summary><b>Read aloud</b></summary>
<br>

Needs only the 35 MB voice model. Read a sentence and see which words were recognised. This is not a score for your pronunciation.

</details>

<details>
<summary><b>Progress</b></summary>
<br>

A day streak, your speaking speed over time, and a phrasebook with the corrections you keep.

<img src="docs/media/progress-dark.jpg" alt="Streak and phrasebook" width="300">

</details>

## Gallery

Click a picture to see it full size.

<table>
<tr><td width="33%" align="center"><a href="docs/media/scenes.jpg"><img src="docs/media/scenes.jpg" alt="Scenes"></a><br>Scenes</td><td width="33%" align="center"><a href="docs/media/feedback.jpg"><img src="docs/media/feedback.jpg" alt="Feedback"></a><br>Feedback</td><td width="33%" align="center"><a href="docs/media/settings.jpg"><img src="docs/media/settings.jpg" alt="Settings"></a><br>Settings</td></tr>
<tr><td width="33%" align="center"><a href="docs/media/scenes-dark.jpg"><img src="docs/media/scenes-dark.jpg" alt="Scenes, dark"></a><br>Scenes, dark</td><td width="33%" align="center"><a href="docs/media/conversation-dark.jpg"><img src="docs/media/conversation-dark.jpg" alt="Conversation, dark"></a><br>Conversation, dark</td><td width="33%" align="center"><a href="docs/media/progress-dark.jpg"><img src="docs/media/progress-dark.jpg" alt="Progress, dark"></a><br>Progress, dark</td></tr>
</table>

## Models

| Model | Size | Phone memory |
|---|---|---|
| English voice | 35 MB | 3 GB |
| Qwen3 0.6B | 614 MB | 4 GB |
| Qwen2.5 1.5B | 1.6 GB | 6 GB |
| Gemma 4 E2B | 2.6 GB | 8 GB |

You need the English voice and one of the other three. The memory limits are estimates, and only Qwen3 0.6B has been tested so far. Android 11 or later (arm64), or iOS 16 or later.

## Privacy

- Speech, replies and corrections are computed on the phone. The network is used only to download the models.
- Audio is never stored.
- The text of your conversations is kept in a database on the phone. If the phone's own cloud backup is on, it is part of that.
- "Delete my data" in the settings removes it.

## How it works

```
mic ─▶ TinyASR ─▶ VoiceSession ─▶ LiteRT-LM ─▶ sentence by sentence ─▶ phone's voice
       (Rust, own    (state machine,   (Qwen3, Qwen2.5
        isolate)      mic off while     or Gemma 4)
                      Tiya speaks)
                           │
                           ▼
                 metrics in Dart, corrections by the LLM ─▶ SQLite
```

| Part | Where |
|---|---|
| Screens, database, metrics | `lib/` |
| Engines, model downloads, conversation | `packages/voice_core/` |
| Models, pinned by commit and SHA-256 | `assets/models.json` |

## Development

<details>
<summary><b>Checks</b></summary>
<br>

```sh
flutter analyze
flutter test
cd packages/voice_core && flutter test
```

`flutter test tools/app_icon.dart` draws the app icons from the parrot in the app.

</details>

<details>
<summary><b>Release builds</b></summary>
<br>

```sh
flutter build apk --release      # or appbundle, for Play
flutter build ios --release
```

Android releases are signed with the debug key until you add your own. Keep the key file and its passwords safe: without them an app in the store cannot be updated.

```sh
keytool -genkeypair -v -keystore android/tiya.jks -alias tiya \
  -keyalg RSA -keysize 4096 -validity 10000
```

Then create `android/key.properties` (git ignores both files):

```properties
storeFile=tiya.jks
storePassword=...
keyAlias=tiya
keyPassword=...
```

</details>

- [SPEC.md](SPEC.md): what is being built, milestone by milestone.
- [DECISIONS.md](DECISIONS.md): verified facts, measurements and deviations.
- [TODO.md](TODO.md): what is left, and what to test on real phones.

## Credits

Speech recognition is [TinyASR](https://github.com/dkaraush/tinyasr) (Apache-2.0), copied into `packages/voice_core/native/tinyasr` with its license. The language models run on [LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM) through [flutter_edge_ai](https://pub.dev/packages/flutter_edge_ai), and are downloaded from Hugging Face under Apache-2.0.
