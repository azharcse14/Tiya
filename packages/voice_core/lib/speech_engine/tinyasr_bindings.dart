/// The part of `tinyasr.h` (API version 10) that the app uses.
@DefaultAsset('package:voice_core/tinyasr')
library;

import 'dart:ffi';

import 'package:ffi/ffi.dart';

final class Models extends Opaque {}

final class Session extends Opaque {}

@Native<Uint32 Function()>(symbol: 'tinyasr_version')
external int version();

@Native<
  Pointer<Models> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Size)
>(symbol: 'tinyasr_load_file')
external Pointer<Models> loadFile(
  Pointer<Utf8> asr,
  Pointer<Utf8> vad,
  Pointer<Utf8> error,
  int errorLength,
);

@Native<Void Function(Pointer<Models>)>(symbol: 'tinyasr_free')
external void freeModels(Pointer<Models> models);

@Native<Double Function()>(symbol: 'tiya_clock')
external double clock();

@Native<
  Pointer<Session> Function(
    Pointer<Models>,
    Pointer<Utf8>,
    Pointer<NativeFunction<Double Function()>>,
    Uint32,
    Int,
    Pointer<Utf8>,
    Size,
  )
>(symbol: 'tinyasr_session_new')
external Pointer<Session> newSession(
  Pointer<Models> models,
  Pointer<Utf8> language,
  Pointer<NativeFunction<Double Function()>> clock,
  int beam,
  int lowCpu,
  Pointer<Utf8> error,
  int errorLength,
);

@Native<Pointer<Utf8> Function(Pointer<Session>, Pointer<Float>, Size)>(
  symbol: 'tinyasr_session_push',
)
external Pointer<Utf8> push(Pointer<Session> s, Pointer<Float> pcm, int length);

@Native<Pointer<Utf8> Function(Pointer<Session>)>(
  symbol: 'tinyasr_session_finish',
)
external Pointer<Utf8> finish(Pointer<Session> session);

@Native<Void Function(Pointer<Session>)>(symbol: 'tinyasr_session_free')
external void freeSession(Pointer<Session> session);
