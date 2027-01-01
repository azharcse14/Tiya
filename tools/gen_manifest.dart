// Developer tool: writes assets/models.json from the Hugging Face API.
//
//   dart run tools/gen_manifest.dart
//
// Uses no token on purpose: a file that needs a login fails here, because it
// would also fail in the app.
import 'dart:convert';
import 'dart:io';

typedef Source = ({
  String id,
  String type,
  String title,
  String repo,
  String path,
  int minRamGB,

  /// A commit to stay on, or null for the newest one.
  String? commit,
});

const sources = <Source>[
  (
    id: 'asr-en',
    type: 'asr',
    title: 'English voice',
    repo: 'TelegramMessenger/TinyASR',
    path: 'models/en-ru-uk.tzf.gz',
    minRamGB: 3,
    commit: '688bb321efd4609a4ff1378647faba0a6ce4e48e',
  ),
  (
    id: 'vad',
    type: 'vad',
    title: 'Voice detector',
    repo: 'TelegramMessenger/TinyASR',
    path: 'models/silero_vad.onnx.gz',
    minRamGB: 3,
    commit: '688bb321efd4609a4ff1378647faba0a6ce4e48e',
  ),
  (
    id: 'llm-light',
    type: 'llm',
    title: 'Qwen3 0.6B',
    repo: 'litert-community/Qwen3-0.6B',
    path: 'Qwen3-0.6B.litertlm',
    minRamGB: 4,
    commit: '8d42ab5f1db14cad987fac57aeb17d070f9e180d',
  ),
  (
    id: 'llm-mid',
    type: 'llm',
    title: 'Qwen2.5 1.5B',
    repo: 'litert-community/Qwen2.5-1.5B-Instruct',
    path: 'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
    minRamGB: 6,
    commit: '60257f9f1d00ca1f24cc5ce3b829b4139be1ca2b',
  ),
  (
    id: 'llm-best',
    type: 'llm',
    title: 'Gemma 4 E2B',
    repo: 'litert-community/gemma-4-E2B-it-litert-lm',
    path: 'gemma-4-E2B-it.litertlm',
    minRamGB: 8,
    // The build in the flutter_edge_ai_litertlm 1.25.2 catalog.
    commit: 'b3ca0d2f076785a8f4b2219ddbd2bdb99954eae1',
  ),
];

final _http = HttpClient();

Future<HttpClientResponse> _get(Uri url, {String? range}) async {
  final request = await _http.getUrl(url);
  if (range != null) request.headers.set('range', range);
  final response = await request.close();
  if (response.statusCode != 200 && response.statusCode != 206) {
    throw StateError('HTTP ${response.statusCode} without a login: $url');
  }
  return response;
}

Future<dynamic> _json(Uri url) async =>
    jsonDecode(await utf8.decodeStream(await _get(url)));

Future<Map<String, dynamic>> _entry(Source s) async {
  const host = 'https://huggingface.co';
  final info = await _json(
    Uri.parse('$host/api/models/${s.repo}/revision/${s.commit ?? 'main'}'),
  ) as Map<String, dynamic>;
  final commit = info['sha'] as String;
  if (info['gated'] != false) throw StateError('${s.repo} needs a login');
  final license = (info['cardData'] as Map?)?['license'];
  if (license != 'apache-2.0') {
    throw StateError('${s.repo}: check the license ($license)');
  }

  final slash = s.path.lastIndexOf('/');
  final folder = slash < 0 ? '' : '/${s.path.substring(0, slash)}';
  final tree = await _json(
    Uri.parse('$host/api/models/${s.repo}/tree/$commit$folder'),
  ) as List;
  final file = tree.cast<Map<String, dynamic>>().firstWhere(
    (f) => f['path'] == s.path,
    orElse: () => throw StateError('${s.path} is not in ${s.repo}'),
  );
  final lfs = file['lfs'] as Map<String, dynamic>;
  final url = Uri.parse('$host/${s.repo}/resolve/$commit/${s.path}');
  final gz = s.path.endsWith('.gz');

  // The last 4 bytes of a gzip file are its unpacked size, little endian.
  // Reading them also proves that the file downloads without a login.
  final tail = await (await _get(
    url,
    range: 'bytes=-4',
  )).expand((chunk) => chunk).toList();
  if (tail.length != 4) throw StateError('$url ignores range requests');
  return {
    'id': s.id,
    'type': s.type,
    'title': s.title,
    'url': '$url',
    'mirrorUrl': null,
    'compressed': gz ? 'gzip' : null,
    'sizeBytes': lfs['size'],
    if (gz)
      'unpackedBytes': tail[0] | tail[1] << 8 | tail[2] << 16 | tail[3] << 24,
    'sha256': lfs['oid'],
    'minRamGB': s.minRamGB,
    'license': 'Apache-2.0',
  };
}

Future<void> main() async {
  final models = await Future.wait(sources.map(_entry));
  final json = const JsonEncoder.withIndent('  ')
      .convert({'schema': 1, 'models': models});
  await File('assets/models.json').writeAsString('$json\n');
  for (final m in models) {
    stdout.writeln('${m['id']}: ${m['sizeBytes']} bytes');
  }
  _http.close();
}
