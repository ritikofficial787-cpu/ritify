class PlaybackQueue<T> {
  List<T> _tracks = const [];
  int _index = -1;

  bool get canMovePrevious => _index > 0;
  bool get canMoveNext => _index >= 0 && _index < _tracks.length - 1;
  int get length => _tracks.length;
  T? get nextTrack => canMoveNext ? _tracks[_index + 1] : null;

  void start(List<T> tracks, int index) {
    if (index < 0 || index >= tracks.length) {
      throw RangeError.index(index, tracks);
    }
    _tracks = List.unmodifiable(tracks);
    _index = index;
  }

  T? movePrevious() {
    if (!canMovePrevious) return null;
    return _tracks[--_index];
  }

  T? moveNext() {
    if (!canMoveNext) return null;
    return _tracks[++_index];
  }
}
