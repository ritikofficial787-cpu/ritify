import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../models/music_track.dart';

class YouTubeMusicService {
  static final _homeUri = Uri.https('music.youtube.com', '/');
  static final _searchUri = Uri.https(
    'music.youtube.com',
    '/youtubei/v1/search',
    {'prettyPrint': 'false'},
  );
  static final _browseUri = Uri.https(
    'music.youtube.com',
    '/youtubei/v1/browse',
    {'prettyPrint': 'false'},
  );
  static final _versionPattern = RegExp(
    r'"INNERTUBE_CLIENT_VERSION"\s*:\s*"([^"]+)"',
  );
  static final _timePattern = RegExp(r'^\d{1,2}:\d{2}(?::\d{2})?$');
  static const _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
      'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36';

  YouTubeMusicService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _clientVersion;

  Future<List<MusicTrack>> searchSongs(String query) async {
    final response = await _request(_searchUri, {
      'query': query,
      'params': 'EgWKAQIIAWoKEAkQBRAKEAMQBA%3D%3D',
    });
    return parseSearchResponse(response);
  }

  Future<List<MusicTrack>> loadHomeSongs() async {
    final response = await _request(_browseUri, {'browseId': 'FEmusic_home'});
    return parseSearchResponse(response);
  }

  Future<Map<String, dynamic>> _request(
    Uri uri,
    Map<String, dynamic> payload,
  ) async {
    final version = await _getClientVersion();
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final client = <String, dynamic>{
      'clientName': 'WEB_REMIX',
      'clientVersion': version,
      if (locale.languageCode.isNotEmpty) 'hl': locale.languageCode,
      if (locale.countryCode?.isNotEmpty == true) 'gl': locale.countryCode,
    };
    final response = await _client.post(
      uri,
      headers: const {
        'Content-Type': 'application/json',
        'Origin': 'https://music.youtube.com',
        'Referer': 'https://music.youtube.com/',
        'User-Agent': _userAgent,
      },
      body: jsonEncode({
        'context': {'client': client},
        ...payload,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'YouTube Music returned HTTP ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Unexpected search response.');
    }
    return decoded;
  }

  Future<String> _getClientVersion() async {
    final cached = _clientVersion;
    if (cached != null) return cached;

    final response = await _client.get(
      _homeUri,
      headers: const {'User-Agent': _userAgent},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Could not initialize YouTube Music (HTTP ${response.statusCode}).',
      );
    }
    final match = _versionPattern.firstMatch(response.body);
    if (match == null) {
      throw const FormatException(
        'YouTube Music client version was not found.',
      );
    }
    _clientVersion = match.group(1)!;
    return _clientVersion!;
  }

  List<MusicTrack> parseSearchResponse(Map<String, dynamic> response) {
    final tracks = <MusicTrack>[];
    final seenIds = <String>{};

    void visit(dynamic value) {
      if (value is Map<String, dynamic>) {
        final renderer = value['musicResponsiveListItemRenderer'];
        if (renderer is Map<String, dynamic>) {
          final track = _parseTrack(renderer);
          if (track != null && seenIds.add(track.id)) tracks.add(track);
        }
        for (final child in value.values) {
          visit(child);
        }
      } else if (value is List<dynamic>) {
        for (final child in value) {
          visit(child);
        }
      }
    }

    visit(response);
    return tracks;
  }

  MusicTrack? _parseTrack(Map<String, dynamic> renderer) {
    final flexColumns = renderer['flexColumns'];
    if (flexColumns is! List<dynamic> || flexColumns.isEmpty) return null;

    final firstColumn = flexColumns.first;
    final title = _columnText(firstColumn);
    if (title.isEmpty) return null;

    final id = _videoId(renderer);
    if (id == null || id.isEmpty) return null;

    final artistRuns = flexColumns.length > 1
        ? _columnRuns(flexColumns[1])
        : <Map<String, dynamic>>[];
    final artists = _artistNames(artistRuns);
    final thumbnail = _thumbnailUrl(renderer);
    final duration = _duration(renderer);
    return MusicTrack(
      id: id,
      title: title,
      artists: artists,
      thumbnail: thumbnail,
      durationLabel: duration,
    );
  }

  String _columnText(dynamic column) {
    final runs = _columnRuns(column);
    return runs
        .map((run) => run['text'] is String ? run['text'] as String : '')
        .join()
        .trim();
  }

  List<Map<String, dynamic>> _columnRuns(dynamic column) {
    if (column is! Map<String, dynamic>) return const [];
    final columnRenderer = column['musicResponsiveListItemFlexColumnRenderer'];
    if (columnRenderer is! Map<String, dynamic>) return const [];
    final text = columnRenderer['text'];
    if (text is! Map<String, dynamic>) return const [];
    final runs = text['runs'];
    if (runs is! List<dynamic>) return const [];
    return runs.whereType<Map<String, dynamic>>().toList();
  }

  List<String> _artistNames(List<Map<String, dynamic>> runs) {
    final linked = <String>[];
    for (final run in runs) {
      final text = run['text'];
      final endpoint = run['navigationEndpoint'];
      if (text is! String || text.trim().isEmpty || text.trim() == '•') {
        continue;
      }
      if (endpoint is Map<String, dynamic> &&
          endpoint['browseEndpoint'] is Map<String, dynamic>) {
        linked.add(text.trim());
      }
    }
    if (linked.isNotEmpty) return linked;

    final joined = runs
        .map((run) => run['text'] is String ? run['text'] as String : '')
        .join()
        .split('•')
        .first
        .trim();
    return joined.isEmpty ? const [] : [joined];
  }

  String? _videoId(Map<String, dynamic> renderer) {
    final playlistItemData = renderer['playlistItemData'];
    if (playlistItemData is Map<String, dynamic> &&
        playlistItemData['videoId'] is String) {
      return playlistItemData['videoId'] as String;
    }
    final endpoint = renderer['navigationEndpoint'];
    if (endpoint is Map<String, dynamic>) {
      final watch = endpoint['watchEndpoint'];
      if (watch is Map<String, dynamic> && watch['videoId'] is String) {
        return watch['videoId'] as String;
      }
    }
    final columns = renderer['flexColumns'];
    if (columns is List<dynamic> && columns.isNotEmpty) {
      for (final run in _columnRuns(columns.first)) {
        final navigation = run['navigationEndpoint'];
        if (navigation is Map<String, dynamic>) {
          final watch = navigation['watchEndpoint'];
          if (watch is Map<String, dynamic> && watch['videoId'] is String) {
            return watch['videoId'] as String;
          }
        }
      }
    }
    return null;
  }

  String? _thumbnailUrl(dynamic value) {
    if (value is Map<String, dynamic>) {
      final thumbnails = value['thumbnails'];
      if (thumbnails is List<dynamic> && thumbnails.isNotEmpty) {
        for (final thumbnail in thumbnails.reversed) {
          if (thumbnail is Map<String, dynamic> && thumbnail['url'] is String) {
            return thumbnail['url'] as String;
          }
        }
      }
      for (final child in value.values) {
        final found = _thumbnailUrl(child);
        if (found != null) return found;
      }
    } else if (value is List<dynamic>) {
      for (final child in value) {
        final found = _thumbnailUrl(child);
        if (found != null) return found;
      }
    }
    return null;
  }

  String _duration(Map<String, dynamic> renderer) {
    final text = _findText(renderer['fixedColumns']);
    return text != null && _timePattern.hasMatch(text) ? text : '';
  }

  String? _findText(dynamic value) {
    if (value is Map<String, dynamic>) {
      final text = value['text'];
      if (text is Map<String, dynamic>) {
        final runs = text['runs'];
        if (runs is List<dynamic>) {
          final joined = runs
              .whereType<Map<String, dynamic>>()
              .map((run) => run['text'] is String ? run['text'] as String : '')
              .join()
              .trim();
          if (_timePattern.hasMatch(joined)) return joined;
        }
      }
      for (final child in value.values) {
        final found = _findText(child);
        if (found != null) return found;
      }
    } else if (value is List<dynamic>) {
      for (final child in value) {
        final found = _findText(child);
        if (found != null) return found;
      }
    }
    return null;
  }

  void close() => _client.close();
}

class HttpException implements Exception {
  const HttpException(this.message);

  final String message;

  @override
  String toString() => message;
}
