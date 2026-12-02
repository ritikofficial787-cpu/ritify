import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/services/youtube_audio_stream_resolver.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() {
  test('reuses an in-flight resolution and caches its result', () async {
    final response = Completer<Iterable<AudioOnlyStreamInfo>>();
    var loadCount = 0;
    final resolver = YouTubeAudioStreamResolver(
      loadAudioStreams: (_) {
        loadCount++;
        return response.future;
      },
    );

    final first = resolver.resolve('video-id');
    final second = resolver.resolve('video-id');
    expect(loadCount, 1);

    response.complete([_aacStream()]);
    expect(await first, same(await second));
    expect(await resolver.resolve('video-id'), same(await first));
    expect(loadCount, 1);
  });

  test(
    'retries with the watch page when the fast path is unplayable',
    () async {
      var fallbackLoadCount = 0;
      final resolver = YouTubeAudioStreamResolver(
        loadAudioStreams: (_) async {
          throw VideoUnplayableException('The page needs to be reloaded.');
        },
        loadFallbackAudioStreams: (_) async {
          fallbackLoadCount++;
          return [_aacStream()];
        },
      );

      final stream = await resolver.resolve('video-id');

      expect(stream.tag, 140);
      expect(fallbackLoadCount, 1);
    },
  );

  test(
    'retries with the watch page when the fast path has no AAC stream',
    () async {
      var fallbackLoadCount = 0;
      final resolver = YouTubeAudioStreamResolver(
        loadAudioStreams: (_) async => <AudioOnlyStreamInfo>[],
        loadFallbackAudioStreams: (_) async {
          fallbackLoadCount++;
          return [_aacStream()];
        },
      );

      expect((await resolver.resolve('video-id')).tag, 140);
      expect(fallbackLoadCount, 1);
    },
  );
}

AudioOnlyStreamInfo _aacStream() => AudioOnlyStreamInfo.fromJson({
  'videoId': {'value': 'video-id'},
  'tag': 140,
  'url': 'https://example.test/videoplayback',
  'container': {'name': 'mp4'},
  'size': {'totalBytes': 1000000},
  'bitrate': {'bitsPerSecond': 128000},
  'audioCodec': 'mp4a.40.2',
  'qualityLabel': '',
  'fragments': <dynamic>[],
  'codec': 'audio/mp4; codecs=mp4a.40.2',
  'audioTrack': null,
});
