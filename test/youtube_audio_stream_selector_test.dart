import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'package:metrolist_flutter/services/youtube_audio_stream_selector.dart';

void main() {
  test('selects the highest-bitrate AAC stream instead of WebM Opus', () {
    final selected = selectAndroidAudioStream([
      _audioStream(
        container: 'webm',
        audioCodec: 'opus',
        bitrate: 160000,
        tag: 251,
      ),
      _audioStream(
        container: 'mp4',
        audioCodec: 'mp4a.40.2',
        bitrate: 128000,
        tag: 140,
      ),
      _audioStream(
        container: 'mp4',
        audioCodec: 'mp4a.40.5',
        bitrate: 48000,
        tag: 139,
      ),
    ]);

    expect(selected.tag, 140);
    expect(selected.container, StreamContainer.mp4);
    expect(selected.audioCodec, 'mp4a.40.2');
  });

  test('reports when YouTube provides no AAC stream', () {
    expect(
      () => selectAndroidAudioStream([
        _audioStream(
          container: 'webm',
          audioCodec: 'opus',
          bitrate: 160000,
          tag: 251,
        ),
      ]),
      throwsStateError,
    );
  });
}

AudioOnlyStreamInfo _audioStream({
  required String container,
  required String audioCodec,
  required int bitrate,
  required int tag,
}) {
  final mediaType = container == 'mp4' ? 'audio/mp4' : 'audio/webm';
  return AudioOnlyStreamInfo.fromJson({
    'videoId': {'value': 'dQw4w9WgXcQ'},
    'tag': tag,
    'url': 'https://example.test/videoplayback',
    'container': {'name': container},
    'size': {'totalBytes': 1000000},
    'bitrate': {'bitsPerSecond': bitrate},
    'audioCodec': audioCodec,
    'qualityLabel': '',
    'fragments': <dynamic>[],
    'codec': '$mediaType; codecs=$audioCodec',
    'audioTrack': null,
  });
}
