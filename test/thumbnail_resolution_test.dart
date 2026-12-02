import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/services/thumbnail_resolution.dart';

void main() {
  test('requests a larger YouTube Music thumbnail variant', () {
    expect(
      highResolutionThumbnailUrl(
        'https://lh3.googleusercontent.com/cover=w120-h120-l90-rj',
      ),
      'https://lh3.googleusercontent.com/cover=w544-h544-l90-rj',
    );
  });

  test('leaves other thumbnail URLs unchanged', () {
    const url = 'https://example.test/cover-large.jpg';
    expect(highResolutionThumbnailUrl(url), url);
    expect(highResolutionThumbnailUrl(null), isNull);
  });
}
