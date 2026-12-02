import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'youtube_audio_stream_selector.dart';

class YouTubeAudioStreamResolver {
  YouTubeAudioStreamResolver({
    required this.loadAudioStreams,
    this.loadFallbackAudioStreams,
    this.cacheDuration = const Duration(minutes: 3),
  });

  final Future<Iterable<AudioOnlyStreamInfo>> Function(String videoId)
  loadAudioStreams;
  final Future<Iterable<AudioOnlyStreamInfo>> Function(String videoId)?
  loadFallbackAudioStreams;
  final Duration cacheDuration;
  final _cache = <String, _CachedAudioStream>{};
  final _pending = <String, Future<AudioOnlyStreamInfo>>{};

  Future<AudioOnlyStreamInfo> resolve(String videoId) {
    final cached = _cache[videoId];
    if (cached != null && cached.expiresAt.isAfter(DateTime.now())) {
      return Future.value(cached.stream);
    }

    return _pending.putIfAbsent(videoId, () async {
      try {
        final stream = await _resolveStream(videoId);
        _cache[videoId] = _CachedAudioStream(
          stream,
          DateTime.now().add(cacheDuration),
        );
        return stream;
      } finally {
        _pending.remove(videoId);
      }
    });
  }

  Future<AudioOnlyStreamInfo> _resolveStream(String videoId) async {
    try {
      return selectAndroidAudioStream(await loadAudioStreams(videoId));
    } on VideoUnplayableException {
      return _loadFallbackStream(videoId);
    } on StateError {
      return _loadFallbackStream(videoId);
    }
  }

  Future<AudioOnlyStreamInfo> _loadFallbackStream(String videoId) async {
    final fallbackLoader = loadFallbackAudioStreams;
    if (fallbackLoader == null) {
      throw StateError('No fallback audio stream loader is configured.');
    }
    return selectAndroidAudioStream(await fallbackLoader(videoId));
  }
}

class _CachedAudioStream {
  const _CachedAudioStream(this.stream, this.expiresAt);

  final AudioOnlyStreamInfo stream;
  final DateTime expiresAt;
}
