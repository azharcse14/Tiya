import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

/// A download kept on disk as chunks, so that a killed app loses at most the
/// chunks in flight. The folder is the only record of what has arrived.
class ChunkedFile {
  ChunkedFile(
    this.target, {
    required this.url,
    required this.size,
    required this.wifiOnly,
    required this.chunkSize,
  });

  /// Finished file; the chunks are in a folder next to it.
  final File target;
  final Uri url;
  final int size;
  final bool wifiOnly;
  final int chunkSize;

  static const suffix = '.chunks';
  Directory get folder => Directory('${target.path}$suffix');
  File get _info => File('${folder.path}/info.json');
  File get _joined => File('${folder.path}/joined');
  File chunk(int i) => File('${folder.path}/$i');

  int get count => (size / chunkSize).ceil();
  int lengthOf(int i) => i == count - 1 ? size - i * chunkSize : chunkSize;

  /// The HTTP range of chunk [i], both ends included.
  String rangeOf(int i) =>
      'bytes=${i * chunkSize}-${i * chunkSize + lengthOf(i) - 1}';

  Future<void> save() async {
    await folder.create(recursive: true);
    await _info.writeAsString(
      jsonEncode({
        'url': '$url',
        'size': size,
        'wifiOnly': wifiOnly,
        'chunkSize': chunkSize,
      }),
      flush: true,
    );
  }

  /// The downloads an earlier run left in [directory]. Broken ones are removed.
  static Future<List<ChunkedFile>> restoreAll(Directory directory) async {
    final found = <ChunkedFile>[];
    for (final entry in directory.listSync().whereType<Directory>()) {
      if (!entry.path.endsWith(suffix)) continue;
      try {
        final json = jsonDecode(
          File('${entry.path}/info.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        found.add(
          ChunkedFile(
            File(entry.path.substring(0, entry.path.length - suffix.length)),
            url: Uri.parse(json['url'] as String),
            size: json['size'] as int,
            wifiOnly: json['wifiOnly'] as bool,
            chunkSize: json['chunkSize'] as int,
          ),
        );
      } on Object {
        await entry.delete(recursive: true);
      }
    }
    return found;
  }

  int get _joinedCount =>
      _joined.existsSync() ? _joined.lengthSync() ~/ chunkSize : 0;

  bool has(int i) {
    final file = chunk(i);
    return i < _joinedCount ||
        file.existsSync() && file.lengthSync() == lengthOf(i);
  }

  List<int> get missing => [
    for (var i = 0; i < count; i++)
      if (!has(i)) i,
  ];

  /// Puts all chunks together as [target] and removes the folder. Each chunk
  /// is deleted once appended, so this needs one spare chunk of space, and it
  /// can be repeated after a crash.
  Future<void> join() {
    final (path, n, step) = (target.path, count, chunkSize);
    return Isolate.run(() => _join(path, n, step));
  }

  static void _join(String target, int count, int chunkSize) {
    final folder = '$target$suffix';
    final joined = File('$folder/joined');
    final start = joined.existsSync() ? joined.lengthSync() ~/ chunkSize : 0;
    final out = joined.openSync(mode: FileMode.append);
    try {
      out.truncateSync(start * chunkSize); // Drop a half-written chunk.
      out.setPositionSync(start * chunkSize);
      for (var i = start; i < count; i++) {
        final chunk = File('$folder/$i');
        final input = chunk.openSync();
        try {
          for (
            var data = input.readSync(1 << 20);
            data.isNotEmpty;
            data = input.readSync(1 << 20)
          ) {
            out.writeFromSync(data);
          }
        } finally {
          input.closeSync();
        }
        out.flushSync();
        chunk.deleteSync();
      }
    } finally {
      out.closeSync();
    }
    joined.renameSync(target);
    Directory(folder).deleteSync(recursive: true);
  }

  Future<void> discard() async {
    if (folder.existsSync()) await folder.delete(recursive: true);
  }
}
