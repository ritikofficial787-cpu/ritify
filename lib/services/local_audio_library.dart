import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/music_track.dart';

class LocalAudioLibrary {
  LocalAudioLibrary({
    required Directory storageDirectory,
    required this._preferences,
  }) : _storageDirectory = Directory(
         '${storageDirectory.path}${Platform.pathSeparator}offline_audio',
       );

  static const _tracksKey = 'offline_audio_tracks';

  final Directory _storageDirectory;
  final SharedPreferences _preferences;

  List<MusicTrack> loadTracks() {
    final storedTracks = _preferences.getStringList(_tracksKey) ?? const [];
    return storedTracks
        .map(
          (entry) =>
              MusicTrack.fromJson(jsonDecode(entry) as Map<String, dynamic>),
        )
        .toList();
  }

  Future<MusicTrack> importFile({
    required File source,
    required String fileName,
  }) async {
    if (!await source.exists()) {
      throw FileSystemException('The selected audio file is unavailable.');
    }
    if (await source.length() == 0) {
      throw const FileSystemException('The selected audio file is empty.');
    }

    await _storageDirectory.create(recursive: true);
    final safeName = fileName
        .replaceAll(RegExp(r'[^A-Za-z0-9._ -]'), '_')
        .trim();
    final fileLabel = safeName.isEmpty ? 'audio' : safeName;
    var timestamp = DateTime.now().microsecondsSinceEpoch;
    File destinationFor(int value) => File(
      '${_storageDirectory.path}${Platform.pathSeparator}'
      '${value}_$fileLabel',
    );
    var destination = destinationFor(timestamp);
    while (await destination.exists()) {
      timestamp++;
      destination = destinationFor(timestamp);
    }
    await source.copy(destination.path);

    final extension = fileLabel.lastIndexOf('.');
    final title = extension > 0 ? fileLabel.substring(0, extension) : fileLabel;
    final track = MusicTrack(
      id: 'local-$timestamp',
      title: title,
      artists: const [],
      thumbnail: null,
      durationLabel: '',
      localFilePath: destination.path,
    );
    try {
      final updatedTracks = [...loadTracks(), track];
      final saved = await _preferences.setStringList(
        _tracksKey,
        updatedTracks.map((item) => jsonEncode(item.toJson())).toList(),
      );
      if (!saved) {
        throw StateError('The offline library could not be saved.');
      }
    } catch (_) {
      await destination.delete();
      rethrow;
    }
    return track;
  }

  Future<void> removeTrack(MusicTrack track) async {
    final updatedTracks = loadTracks()
        .where((item) => item.id != track.id)
        .toList();
    final saved = await _preferences.setStringList(
      _tracksKey,
      updatedTracks.map((item) => jsonEncode(item.toJson())).toList(),
    );
    if (!saved) {
      throw StateError('The offline library could not be saved.');
    }

    final filePath = track.localFilePath;
    if (filePath != null) {
      final file = File(filePath);
      if (file.absolute.parent.path != _storageDirectory.absolute.path) {
        throw StateError('The selected file is outside the offline library.');
      }
      if (await file.exists()) await file.delete();
    }
  }
}
