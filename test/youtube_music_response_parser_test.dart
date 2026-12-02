import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/services/youtube_music_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses the search endpoint for song searches', () async {
    final requests = <http.Request>[];
    final service = YouTubeMusicService(
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/') {
          return http.Response('"INNERTUBE_CLIENT_VERSION":"1.0"', 200);
        }
        return http.Response('{}', 200);
      }),
    );

    await service.searchSongs('query');
    service.close();

    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/youtubei/v1/search');
  });

  test('uses the browse endpoint for home recommendations', () async {
    final requests = <http.Request>[];
    final service = YouTubeMusicService(
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/') {
          return http.Response('"INNERTUBE_CLIENT_VERSION":"1.0"', 200);
        }
        return http.Response('{}', 200);
      }),
    );

    await service.loadHomeSongs();
    service.close();

    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/youtubei/v1/browse');
  });

  test('parses and de-duplicates song rows from a YouTube Music response', () {
    final service = YouTubeMusicService();
    final row = {
      'musicResponsiveListItemRenderer': {
        'flexColumns': [
          {
            'musicResponsiveListItemFlexColumnRenderer': {
              'text': {
                'runs': [
                  {
                    'text': 'Track title',
                    'navigationEndpoint': {
                      'watchEndpoint': {'videoId': 'video-123'},
                    },
                  },
                ],
              },
            },
          },
          {
            'musicResponsiveListItemFlexColumnRenderer': {
              'text': {
                'runs': [
                  {
                    'text': 'Artist name',
                    'navigationEndpoint': {
                      'browseEndpoint': {'browseId': 'artist-123'},
                    },
                  },
                  {'text': ' • '},
                  {'text': 'Album name'},
                ],
              },
            },
          },
        ],
        'thumbnail': {
          'musicThumbnailRenderer': {
            'thumbnail': {
              'thumbnails': [
                {'url': 'https://example.test/cover-small.jpg'},
                {'url': 'https://example.test/cover-large.jpg'},
              ],
            },
          },
        },
        'fixedColumns': [
          {
            'musicResponsiveListItemFixedColumnRenderer': {
              'text': {
                'runs': [
                  {'text': '3:42'},
                ],
              },
            },
          },
        ],
      },
    };
    final response = {
      'contents': {
        'sectionListRenderer': {
          'contents': [
            row,
            row,
            {
              'musicResponsiveListItemRenderer': {'flexColumns': []},
            },
          ],
        },
      },
    };

    final tracks = service.parseSearchResponse(response);
    service.close();

    expect(tracks, hasLength(1));
    expect(tracks.single.id, 'video-123');
    expect(tracks.single.title, 'Track title');
    expect(tracks.single.artists, ['Artist name']);
    expect(tracks.single.thumbnail, 'https://example.test/cover-large.jpg');
    expect(tracks.single.durationLabel, '3:42');
  });
}
