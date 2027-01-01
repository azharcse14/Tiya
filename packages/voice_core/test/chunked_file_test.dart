import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_core/voice_core.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('tiya_chunks'));
  tearDown(() => dir.deleteSync(recursive: true));

  final data = List.generate(250, (i) => i);
  ChunkedFile make() => ChunkedFile(
    File('${dir.path}/m.part'),
    url: Uri.parse('https://x.test/m'),
    size: data.length,
    wifiOnly: false,
    chunkSize: 100,
  );
  void arrive(ChunkedFile f, int i) =>
      f.chunk(i).writeAsBytesSync(data.skip(i * 100).take(100).toList());

  test('ranges cover the file exactly once', () {
    final file = make();
    expect(
      [for (var i = 0; i < file.count; i++) file.rangeOf(i)],
      ['bytes=0-99', 'bytes=100-199', 'bytes=200-249'],
    );
  });

  test('a new run sees what has arrived and asks only for the rest', () async {
    final before = make();
    await before.save();
    arrive(before, 1);
    before.chunk(2).writeAsBytesSync([1, 2, 3]); // Cut short.

    final after = (await ChunkedFile.restoreAll(dir)).single;
    expect(after.url, before.url);
    expect(after.wifiOnly, isFalse);
    expect(after.missing, [0, 2]);
    arrive(after, 0);
    arrive(after, 2);
    await after.join();
    expect(after.target.readAsBytesSync(), data);
    expect(dir.listSync(), hasLength(1));
  });

  test('joining continues after a crash in the middle', () async {
    final file = make();
    await file.save();
    arrive(file, 1);
    arrive(file, 2);
    // Chunk 0 was appended and deleted; chunk 1 was being written.
    File('${file.folder.path}/joined').writeAsBytesSync(data.sublist(0, 130));
    expect(file.missing, isEmpty);
    await file.join();
    expect(file.target.readAsBytesSync(), data);
  });

  test('a folder without valid info is removed', () async {
    Directory('${dir.path}/x.part.chunks').createSync();
    expect(await ChunkedFile.restoreAll(dir), isEmpty);
    expect(dir.listSync(), isEmpty);
  });
}
