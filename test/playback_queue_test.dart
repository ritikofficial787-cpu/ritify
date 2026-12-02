import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/services/playback_queue.dart';

void main() {
  test('moves through the source list and stops at both ends', () {
    final queue = PlaybackQueue<String>()..start(['a', 'b', 'c'], 1);

    expect(queue.canMovePrevious, isTrue);
    expect(queue.canMoveNext, isTrue);
    expect(queue.nextTrack, 'c');
    expect(queue.moveNext(), 'c');
    expect(queue.nextTrack, isNull);
    expect(queue.canMoveNext, isFalse);
    expect(queue.moveNext(), isNull);
    expect(queue.movePrevious(), 'b');
    expect(queue.movePrevious(), 'a');
    expect(queue.canMovePrevious, isFalse);
    expect(queue.movePrevious(), isNull);
  });

  test('keeps the original source list as the playback queue', () {
    final source = ['recommendation', 'another'];
    final queue = PlaybackQueue<String>()..start(source, 0);
    source.clear();

    expect(queue.moveNext(), 'another');
  });
}
