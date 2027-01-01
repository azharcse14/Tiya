import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import 'reply_engine.dart';

/// [ReplyEngine] on LiteRT-LM. Uses the GPU where it can, otherwise the CPU.
class LiteRtReplyEngine implements ReplyEngine {
  /// [pathOf] gives the verified file of a model id.
  LiteRtReplyEngine(this._pathOf);
  final String Function(String modelId) _pathOf;

  static const _types = {
    'llm-light': ModelType.qwen3,
    'llm-mid': ModelType.qwen,
    'llm-best': ModelType.gemma4,
  };
  static Future<void>? _initialized;

  String? _id;
  Future<InferenceModel>? _model;
  Future<InferenceChat> Function()? _openChat;
  Future<InferenceChat>? _chat;

  /// Completes when the running generation has ended; null without one.
  Completer<void>? _turn;
  int _cancels = 0;

  @override
  Future<void> load(String modelId) async {
    if (modelId != _id) {
      // Everything is set before the first await: a chat may start meanwhile.
      _id = modelId;
      final unloading = _unload();
      _model = unloading.then((_) => _load(modelId));
    }
    await _loaded();
  }

  /// The loaded model. A failed load is tried again on the next call.
  Future<InferenceModel> _loaded() async {
    final loading = _model ??= _load(_id ?? (throw StateError('no model')));
    try {
      return await loading;
    } on Object catch (e) {
      if (_model == loading) _model = null;
      debugPrint('LiteRtReplyEngine: load failed, ${e.runtimeType}');
      throw const ReplyLoadFailed();
    }
  }

  Future<InferenceModel> _load(String id) async {
    final time = Stopwatch()..start();
    await (_initialized ??= FlutterEdgeAi.initialize(
      inferenceEngines: const [LiteRtLmEngine()],
    ));
    // Registered every time: on iOS the folder moves with app updates.
    final installed = await FlutterEdgeAi.installModel(
      modelType: _types[id],
      fileType: ModelFileType.litertlm,
    ).fromFile(_pathOf(id)).install(activate: false);
    final model = await FlutterEdgeAi.openModel(
      installed.spec,
      maxTokens: 2048,
    );
    if (kDebugMode) {
      debugPrint(
        'LiteRtReplyEngine: $id on ${model.activeBackend?.name} '
        'in ${time.elapsedMilliseconds} ms',
      );
    }
    return model;
  }

  @override
  Future<void> startChat({
    required String system,
    double? temperature,
    int? topK,
    double? topP,
    Map<String, Object?>? jsonSchema,
  }) async {
    final (old, turn) = (_chat, _turn);
    _chat = null;
    final format = jsonSchema == null
        ? null
        : ResponseFormat.jsonSchema(jsonSchema);
    _openChat = () async {
      await turn?.future;
      await _close(old);
      final model = await _loaded();
      final refusal = format == null ? null : model.refusalFor(format);
      if (kDebugMode && format != null) {
        debugPrint('LiteRtReplyEngine: JSON enforced: ${refusal == null}');
      }
      // The package drops the oldest turns when the context is full.
      return model.openChat(
        systemInstruction: system,
        temperature: temperature,
        topK: topK,
        topP: topP,
        maxOutputTokens: format == null ? 160 : 320,
        responseFormat: refusal == null ? format : null,
      );
    };
    await _opened();
  }

  Future<InferenceChat> _opened() async {
    final opening = _chat ??= (_openChat ?? (throw StateError('no chat')))();
    try {
      return await opening;
    } on Object {
      if (_chat == opening) _chat = null; // The next turn tries again.
      rethrow;
    }
  }

  @override
  Stream<String> send(String userText) async* {
    final cancels = _cancels;
    await _turn?.future;
    final chat = await _opened();
    if (cancels != _cancels) return;
    final turn = _turn = Completer<void>();
    final time = Stopwatch()..start();
    int? first;
    try {
      await chat.addQueryChunk(Message.text(text: userText, isUser: true));
      await for (final part in chat.generateChatResponseAsync()) {
        if (part is! TextResponse) continue;
        first ??= time.elapsedMilliseconds;
        yield part.token;
      }
    } on IncompleteStructuredOutputException {
      // Cut off. The caller checks the JSON.
    } on NonConformingStructuredOutputException {
      // The same.
    } finally {
      _turn = null;
      turn.complete();
      // Numbers only, never the text.
      if (kDebugMode) debugPrint('LiteRtReplyEngine: first text in $first ms');
    }
  }

  @override
  Future<void> cancel() async {
    _cancels++;
    final chat = _chat;
    if (_turn != null) await (await chat)?.stopGeneration();
  }

  @override
  Future<void> dispose() {
    _id = null;
    _openChat = null;
    return _unload();
  }

  Future<void> _unload() async {
    final (chat, model, turn) = (_chat, _model, _turn);
    final stopping = cancel();
    _chat = null;
    _model = null;
    await stopping;
    await turn?.future;
    await _close(chat);
    try {
      await (await model)?.close();
    } on Object {
      // It never loaded.
    }
  }

  Future<void> _close(Future<InferenceChat>? chat) async {
    try {
      await (await chat)?.close();
    } on Object {
      // It never opened.
    }
  }
}
