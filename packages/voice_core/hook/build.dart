import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

/// Builds TinyASR (Rust) for the platform that is being built.
/// Needs cargo and the Rust target: `rustup target add <target>`.
void main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;
  final code = input.config.code;
  final target = switch ((code.targetOS, code.targetArchitecture)) {
    (OS.android, Architecture.arm64) => 'aarch64-linux-android',
    (OS.iOS, Architecture.arm64) =>
      code.iOS.targetSdk == IOSSdk.iPhoneSimulator
          ? 'aarch64-apple-ios-sim'
          : 'aarch64-apple-ios',
    (OS.macOS, Architecture.arm64) => 'aarch64-apple-darwin', // flutter test
    // The app ships arm64 only; Flutter still asks for the others.
    _ => null,
  };
  if (target == null) return;

  final linkArgs = <String>[];
  final environment = <String, String>{};
  if (code.targetOS == OS.android) {
    environment['CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER'] = code
        .cCompiler!
        .compiler
        .toFilePath();
    linkArgs.addAll([
      '--target=$target${code.android.targetNdkApi}',
      '-Wl,-soname,libtiya_asr.so',
    ]);
  } else {
    // Flutter rewrites the install name to one that is longer.
    linkArgs.add('-Wl,-headerpad_max_install_names');
    if (code.targetOS == OS.iOS) {
      environment['IPHONEOS_DEPLOYMENT_TARGET'] =
          '${code.iOS.deploymentVersion.major}.0';
    }
  }
  environment['RUSTFLAGS'] = [for (final arg in linkArgs) '-Clink-arg=$arg']
      .join(' ');

  final native = input.packageRoot.resolve('native/');
  final targetDir = input.outputDirectoryShared.resolve('cargo/');
  // Xcode does not have cargo on its PATH.
  final installed = File('${Platform.environment['HOME']}/.cargo/bin/cargo');
  final result = await Process.run(
    installed.existsSync() ? installed.path : 'cargo',
    ['build', '--release', '--locked', '--target', target],
    workingDirectory: native.toFilePath(),
    environment: {...environment, 'CARGO_TARGET_DIR': targetDir.toFilePath()},
  );
  if (result.exitCode != 0) {
    throw BuildError(message: 'cargo build for $target:\n${result.stderr}');
  }

  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: 'tinyasr',
      linkMode: DynamicLoadingBundled(),
      file: targetDir.resolve(
        '$target/release/${code.targetOS.dylibFileName('tiya_asr')}',
      ),
    ),
  );
  output.dependencies.addAll([
    native.resolve('Cargo.toml'),
    native.resolve('Cargo.lock'),
    native.resolve('src/lib.rs'),
    native.resolve('tinyasr/Cargo.toml'),
  ]);
});
