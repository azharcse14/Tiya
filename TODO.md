# To do

Done: M0 to M4. Left: M5 and M6. Details of each milestone are in [SPEC.md](SPEC.md) §10.

## M5: feedback, metrics, progress

Accept when the test table in the spec (§9) passes.

- [ ] Corrections by the LLM in a separate chat, as JSON, at most 8 sentences (§6.2)
- [ ] Check on each model whether `ResponseFormat.jsonSchema` works before relying on it
- [ ] Metrics in Dart: words per minute, long pauses, fillers, distinct words, useful phrases used (§6.3)
- [ ] Filler count: "um" is dropped and "uh" comes back as "ah", so count "ah" and call the number approximate
- [ ] Database (Drift, §7): sessions, phrasebook, settings; no audio
- [ ] Real streak, WPM chart and phrasebook instead of sample data
- [ ] "Delete my data" removes everything in the database

## M6: accessibility, errors, release

Accept when the full offline flow works on one Android phone and one iPhone.

- [ ] Screen readers, large text, reduced motion, contrast in dark mode
- [ ] Calls and unplugged headphones while Tiya speaks (`audio_session`, otherwise remove that dependency)
- [ ] Release builds for both platforms; check that they log no conversation text
- [ ] Android release signing key (release builds use the debug key now)
- [ ] `flutter_tts` has no Swift Package Manager support; check before a Flutter upgrade
- [ ] README with features, screenshots and how it works

## Owner: test on real phones

Nobody has spoken into a real microphone yet. Everything so far ran on an emulator and a simulator.

Both phones:

- [ ] Shadowing in flight mode: is the text live and correct with a Bangla accent?
- [ ] Is the turn cut off while you think? Then raise the constants in `TurnTracker`
- [ ] Do "um" and "uh" appear in the heard text?
- [ ] A complete scene by voice, on speaker and on headphones: does Tiya ever answer her own voice?
- [ ] Time from the end of speaking to the first word, above all for the first reply
- [ ] A phone call, and unplugging headphones, while listening
- [ ] In a debug run, `TinyAsrEngine: X ms of audio, done after Y ms` should have Y close to X

Android:

- [ ] Close the app during a large download and open it again
- [ ] Switch from Wi-Fi to mobile data during a download
- [ ] Does a 4 GB phone survive Qwen3 0.6B? The app used 2 GB in the emulator. If it is closed by the system, raise `minRamGB` to 6

iPhone:

- [ ] Does Xcode sign with `increased-memory-limit` on a free account? If not, remove it from `Runner.entitlements`
- [ ] Time a model download. In the simulator it was very slow; if it is slow here too, iOS needs another `Fetcher`
- [ ] Voice with the silent switch on, and its volume after the mic was used

Larger models, not run so far:

- [ ] Qwen2.5 1.5B on a phone with 6 GB
- [ ] Gemma 4 E2B on a phone with 8 GB

## Limits

- The App Store needs a paid Apple developer account. A free account can run the app on your own iPhone.
- No mirrors for the models yet (`mirrorUrl` is supported).
