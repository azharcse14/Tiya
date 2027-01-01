sealed class FetchUpdate {
  const FetchUpdate();
}

class FetchProgress extends FetchUpdate {
  const FetchProgress(this.fraction);
  final double fraction;
}

/// The whole file is at its destination. Not verified yet.
class FetchDone extends FetchUpdate {
  const FetchDone();
}

/// What has arrived is kept, so fetching again continues from there.
class FetchFailed extends FetchUpdate {
  const FetchFailed();
}

/// Moves bytes from a URL to a file, surviving connection loss and app kill.
abstract interface class Fetcher {
  /// Starts reporting, and continues transfers an earlier run left behind.
  Future<void> start(
    void Function(String filename, FetchUpdate update) onUpdate,
  );

  /// Writes [size] bytes to [filename] in the model directory.
  Future<void> fetch(
    String filename,
    Uri url, {
    required int size,
    required bool wifiOnly,
  });

  /// Stops the transfer and drops what has arrived.
  Future<void> cancel(String filename);
}
