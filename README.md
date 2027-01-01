# Tiya (টিয়া)

On-device spoken English practice for Bangla speakers. Android (API 30+, arm64) and iOS 16+.

- [SPEC.md](SPEC.md): what is being built, milestone by milestone
- [DECISIONS.md](DECISIONS.md): verified facts, pinned models, deviations
- [TODO.md](TODO.md): what is left, and what to test on real phones

```sh
# Needs Rust; the speech library is built with the app.
rustup target add aarch64-linux-android aarch64-apple-ios aarch64-apple-ios-sim
flutter pub get
flutter analyze
flutter test
flutter run
```
