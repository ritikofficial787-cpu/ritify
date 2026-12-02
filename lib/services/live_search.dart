import 'dart:async';

class LiveSearch<T> {
  LiveSearch({
    required this.search,
    required this.onResults,
    required this.onError,
    required this.onLoading,
    required this.onEmpty,
    this.debounceDuration = const Duration(milliseconds: 400),
  });

  final Future<List<T>> Function(String query) search;
  final void Function(List<T> results) onResults;
  final void Function(Object error) onError;
  final void Function(bool isLoading) onLoading;
  final void Function() onEmpty;
  final Duration debounceDuration;

  Timer? _timer;
  int _revision = 0;
  bool _disposed = false;

  void query(String input, {bool immediate = false}) {
    if (_disposed) return;
    _timer?.cancel();
    final revision = ++_revision;
    final value = input.trim();
    if (value.isEmpty) {
      onLoading(false);
      onEmpty();
      return;
    }

    onLoading(true);
    if (immediate) {
      unawaited(_run(value, revision));
    } else {
      _timer = Timer(debounceDuration, () {
        unawaited(_run(value, revision));
      });
    }
  }

  Future<void> _run(String query, int revision) async {
    try {
      final results = await search(query);
      if (_isCurrent(revision)) onResults(results);
    } catch (error) {
      if (_isCurrent(revision)) onError(error);
    } finally {
      if (_isCurrent(revision)) onLoading(false);
    }
  }

  bool _isCurrent(int revision) => !_disposed && revision == _revision;

  void dispose() {
    _disposed = true;
    _revision++;
    _timer?.cancel();
  }
}
