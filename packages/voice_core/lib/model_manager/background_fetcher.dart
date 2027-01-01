import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';

import 'chunked_file.dart';
import 'fetcher.dart';

/// [Fetcher] on the system's own download service (WorkManager, URLSession),
/// which keeps going when the app is in the background.
///
/// After a killed process that service starts a file from zero, so each file is
/// fetched as [ChunkedFile] chunks and only the missing ones are fetched again.
class BackgroundFetcher implements Fetcher {
  /// [support] is the application support directory; files go to its [folder].
  BackgroundFetcher({
    required this.support,
    required this.cache,
    this.folder = 'models',
    this.chunkSize = 64 << 20,
  });

  final Directory support;
  final Directory cache;
  final String folder;
  final int chunkSize;

  // Scoped: the LLM package uses the same downloader for its own files.
  final _downloader = FileDownloader.scoped('tiya_models');
  final _jobs = <String, _Job>{};
  late final void Function(String, FetchUpdate) _report;

  @override
  Future<void> start(
    void Function(String filename, FetchUpdate update) onUpdate,
  ) async {
    _report = onUpdate;
    // iOS limits this by itself, and waking the app per chunk would slow it.
    await _downloader.configure(
      androidConfig: (Config.holdingQueue, (3, null, null)),
    );
    _downloader.registerCallbacks(
      taskStatusCallback: _onStatus,
      taskProgressCallback: _onProgress,
    );
    await _downloader.resumeFromBackground();
    final left = await ChunkedFile.restoreAll(
      Directory('${support.path}/$folder'),
    );
    if (left.isEmpty) await _removeStrayFiles();
    for (final file in left) {
      final name = file.target.uri.pathSegments.last;
      final job = _jobs[name] = _Job(name, file);
      _reportProgress(job);
      await _continue(job);
    }
  }

  @override
  Future<void> fetch(
    String filename,
    Uri url, {
    required int size,
    required bool wifiOnly,
  }) async {
    final file = ChunkedFile(
      File('${support.path}/$folder/$filename'),
      url: url,
      size: size,
      wifiOnly: wifiOnly,
      chunkSize: chunkSize,
    );
    await file.save();
    final job = _jobs[filename] = _Job(filename, file);
    _reportProgress(job);
    await _continue(job);
  }

  /// Requests what is neither on disk nor on its way, or finishes the file.
  Future<void> _continue(_Job job) async {
    final active = (await _downloader.allTaskIds()).toSet();
    if (_jobs[job.name] != job) return; // Cancelled meanwhile.
    final file = job.file;
    final missing = file.missing;
    if (missing.isEmpty) return _join(job);
    final started = await _downloader.enqueueAll([
      for (final i in missing)
        if (!active.contains('${job.name}/$i'))
          DownloadTask(
            taskId: '${job.name}/$i',
            url: '${file.url}',
            headers: {'Range': file.rangeOf(i)},
            filename: '$i',
            directory: '$folder/${job.name}${ChunkedFile.suffix}',
            baseDirectory: BaseDirectory.applicationSupport,
            updates: Updates.statusAndProgress,
            requiresWiFi: file.wifiOnly,
            // Lower goes first: speech models before the large LLMs.
            priority: file.count == 1 ? 5 : 6,
            // Android stops a worker after 9 minutes; this lets it continue.
            allowPause: true,
            retries: 5,
          ),
    ]);
    if (started.contains(false)) await _fail(job);
  }

  (_Job, int)? _find(Task task) {
    final slash = task.taskId.lastIndexOf('/');
    if (slash < 0) return null;
    final job = _jobs[task.taskId.substring(0, slash)];
    final index = int.tryParse(task.taskId.substring(slash + 1));
    return job == null || index == null ? null : (job, index);
  }

  void _onProgress(TaskProgressUpdate update) {
    // Negative values are state markers, not progress.
    if (update.progress < 0 || update.progress >= 1) return;
    if (_find(update.task) case (final job, final i)) {
      job.partial[i] = update.progress;
      _reportProgress(job);
    }
  }

  void _onStatus(TaskStatusUpdate update) {
    final found = _find(update.task);
    if (found == null) return;
    final (job, i) = found;
    switch (update.status) {
      case TaskStatus.complete:
        job.partial.remove(i);
        // A server that ignores the range sends the wrong length.
        if (!job.file.has(i)) {
          unawaited(_fail(job));
        } else if (job.file.missing.isEmpty) {
          unawaited(_join(job));
        } else {
          _reportProgress(job);
        }
      case TaskStatus.failed || TaskStatus.notFound:
        unawaited(_fail(job));
      case TaskStatus.enqueued ||
          TaskStatus.running ||
          TaskStatus.paused ||
          TaskStatus.waitingToRetry ||
          TaskStatus.canceled:
    }
  }

  void _reportProgress(_Job job) {
    if (_jobs[job.name] != job) return;
    final file = job.file;
    var bytes = 0.0;
    for (var i = 0; i < file.count; i++) {
      bytes += file.lengthOf(i) * (file.has(i) ? 1 : job.partial[i] ?? 0);
    }
    _report(job.name, FetchProgress(bytes / file.size));
  }

  Future<void> _join(_Job job) async {
    if (job.joining) return;
    job.joining = true;
    try {
      await job.file.join();
    } on FileSystemException {
      return _fail(job);
    }
    if (_jobs[job.name] != job) {
      // Cancelled meanwhile.
      if (job.file.target.existsSync()) await job.file.target.delete();
      return;
    }
    _jobs.remove(job.name);
    if (_jobs.isEmpty) await _removeStrayFiles();
    _report(job.name, const FetchDone());
  }

  Future<void> _fail(_Job job) async {
    if (_jobs[job.name] != job) return;
    _jobs.remove(job.name);
    await _cancelTasks(job);
    _report(job.name, const FetchFailed());
  }

  Future<void> _cancelTasks(_Job job) => _downloader.cancelTasksWithIds([
    for (var i = 0; i < job.file.count; i++) '${job.name}/$i',
  ]);

  @override
  Future<void> cancel(String filename) async {
    final job = _jobs.remove(filename);
    if (job != null) await _cancelTasks(job);
    // Also what a failed download kept.
    final folder = Directory(
      '${support.path}/${this.folder}/$filename${ChunkedFile.suffix}',
    );
    if (folder.existsSync()) await folder.delete(recursive: true);
  }

  /// A killed download leaves its temporary file behind (seen on Android).
  Future<void> _removeStrayFiles() async {
    if (!Platform.isAndroid) return;
    if ((await _downloader.allTaskIds()).isNotEmpty) return;
    for (final directory in [support, cache]) {
      for (final file in directory.listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last;
        if (RegExp(r'^com\.bbflight\.background_downloader-?\d+$')
            .hasMatch(name)) {
          await file.delete();
        }
      }
    }
  }
}

class _Job {
  _Job(this.name, this.file);
  final String name;
  final ChunkedFile file;

  /// Progress of the chunks on their way.
  final partial = <int, double>{};
  bool joining = false;
}
