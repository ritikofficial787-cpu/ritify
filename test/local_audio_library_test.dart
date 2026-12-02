import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/services/local_audio_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory temporaryDirectory;
  late LocalAudioLibrary library;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'metrolist-offline-test-',
    );
    library = LocalAudioLibrary(
      storageDirectory: temporaryDirectory,
      preferences: await SharedPreferences.getInstance(),
    );
  });

  tearDown(() async {
    await temporaryDirectory.delete(recursive: true);
  });

  test(
    'copies imported audio into the offline library and persists it',
    () async {
      final source = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}owned-song.mp3',
      );
      await source.writeAsBytes([1, 2, 3, 4]);

      final track = await library.importFile(
        source: source,
        fileName: 'owned-song.mp3',
      );

      expect(track.title, 'owned-song');
      expect(track.localFilePath, isNot(source.path));
      expect(await File(track.localFilePath!).exists(), isTrue);
      expect(library.loadTracks().single.id, track.id);
    },
  );

  test('removing a local track deletes its copied audio file', () async {
    final source = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}owned-song.mp3',
    );
    await source.writeAsBytes([1, 2, 3, 4]);
    final track = await library.importFile(
      source: source,
      fileName: 'owned-song.mp3',
    );

    await library.removeTrack(track);

    expect(library.loadTracks(), isEmpty);
    expect(await File(track.localFilePath!).exists(), isFalse);
  });
}
