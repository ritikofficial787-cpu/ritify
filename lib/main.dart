import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audio_service/audio_service.dart'
    show AudioService, AudioServiceConfig, MediaItem;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart' as audio;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'models/music_track.dart';
import 'services/live_search.dart';
import 'services/local_audio_library.dart';
import 'services/playback_queue.dart';
import 'services/ritify_audio_handler.dart';
import 'services/youtube_audio_stream_resolver.dart';
import 'services/thumbnail_resolution.dart';
import 'services/youtube_music_service.dart';
import 'widgets/now_playing_view.dart';
import 'widgets/settings_page.dart';

const _youtubeAudioUserAgent =
    'com.google.android.youtube/20.10.38 (Linux; U; Android 11) gzip';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final audioHandler = await AudioService.init(
    builder: () => RitifyAudioHandler(
      audio.AudioPlayer(
        userAgent: _youtubeAudioUserAgent,
        useProxyForRequestHeaders: false,
      ),
    ),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.ritify.audio',
      androidNotificationChannelName: 'Ritify',
      androidNotificationChannelDescription: 'Ritify playback controls',
      androidNotificationOngoing: true,
      artDownscaleWidth: 544,
      artDownscaleHeight: 544,
    ),
  );
  runApp(RitifyApp(audioHandler: audioHandler));
}

class RitifyApp extends StatefulWidget {
  const RitifyApp({required this.audioHandler, super.key});

  final RitifyAudioHandler audioHandler;

  @override
  State<RitifyApp> createState() => _RitifyAppState();
}

class _RitifyAppState extends State<RitifyApp> {
  static const _themePreferenceKey = 'ritify_dark_mode';

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _restoreThemeMode();
  }

  Future<void> _restoreThemeMode() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final isDark = preferences.getBool(_themePreferenceKey);
      if (isDark != null && mounted) {
        setState(() {
          _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
        });
      }
    } catch (error) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('Could not load appearance setting: $error')),
        );
      });
    }
  }

  Future<void> _setThemeMode(ThemeMode themeMode) async {
    setState(() => _themeMode = themeMode);
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool(
        _themePreferenceKey,
        themeMode == ThemeMode.dark,
      );
      if (!saved) {
        throw StateError('The appearance setting could not be saved.');
      }
    } catch (error) {
      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('Could not save appearance setting: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ritify',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _themeMode,
      home: MusicHomePage(
        audioHandler: widget.audioHandler,
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFFF3B50),
      brightness: brightness,
      surface: brightness == Brightness.dark
          ? const Color(0xFF151515)
          : const Color(0xFFF7F5F5),
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
      ),
    );
  }
}

class MusicHomePage extends StatefulWidget {
  const MusicHomePage({
    required this.audioHandler,
    required this.themeMode,
    required this.onThemeModeChanged,
    super.key,
  });

  final RitifyAudioHandler audioHandler;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode) onThemeModeChanged;

  @override
  State<MusicHomePage> createState() => _MusicHomePageState();
}

class _MusicHomePageState extends State<MusicHomePage> {
  static const _favoritesKey = 'favorite_tracks';

  final _queryController = TextEditingController();
  final _musicService = YouTubeMusicService();
  audio.AudioPlayer get _audioPlayer => widget.audioHandler.player;
  final _youtube = YoutubeExplode();
  late final _audioStreamResolver = YouTubeAudioStreamResolver(
    loadAudioStreams: (videoId) async {
      final manifest = await _youtube.videos.streamsClient.getManifest(
        videoId,
        requireWatchPage: false,
      );
      return manifest.audioOnly;
    },
    loadFallbackAudioStreams: (videoId) async {
      final manifest = await _youtube.videos.streamsClient.getManifest(
        videoId,
        requireWatchPage: true,
      );
      return manifest.audioOnly;
    },
  );
  final _favorites = <MusicTrack>[];
  final _playbackQueue = PlaybackQueue<MusicTrack>();
  final _localPlaybackQueue = PlaybackQueue<MusicTrack>();
  int _playRequestId = 0;

  List<MusicTrack> _results = [];
  List<MusicTrack> _homeTracks = [];
  List<MusicTrack> _localTracks = [];
  LocalAudioLibrary? _offlineLibrary;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  int _selectedTab = 0;
  bool _isLoadingHome = true;
  bool _isSearching = false;
  bool _isResolvingAudio = false;
  bool _isLoadingOfflineLibrary = true;
  bool _isImportingOfflineAudio = false;
  bool _hasSearched = false;
  String? _errorMessage;
  MusicTrack? _currentTrack;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  bool _isPlaying = false;
  bool _isNowPlayingOpen = false;
  bool _completionHandled = false;
  late final LiveSearch<MusicTrack> _liveSearch;

  @override
  void initState() {
    super.initState();
    widget.audioHandler.onSkipPrevious = () async {
      _moveQueue(forward: false);
    };
    widget.audioHandler.onSkipNext = () async {
      _moveQueue(forward: true);
    };
    _liveSearch = LiveSearch<MusicTrack>(
      search: _musicService.searchSongs,
      onResults: (tracks) {
        if (!mounted) return;
        setState(() {
          _results = tracks;
          _errorMessage = tracks.isEmpty
              ? 'No songs found. Try another search.'
              : null;
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _results = [];
          _errorMessage = 'Search failed: $error';
        });
      },
      onLoading: (isLoading) {
        if (!mounted) return;
        setState(() {
          _isSearching = isLoading;
          if (isLoading) _isLoadingHome = false;
        });
      },
      onEmpty: () {
        if (!mounted) return;
        setState(() {
          _hasSearched = false;
          _results = _homeTracks;
          _errorMessage = null;
        });
      },
    );
    _loadFavorites();
    _loadOfflineLibrary();
    _loadHome();
    _subscriptions.add(
      _audioPlayer.playerStateStream.listen((state) {
        final completedNow =
            state.processingState == audio.ProcessingState.completed &&
            !_completionHandled;
        if (completedNow) _completionHandled = true;
        if (mounted) {
          setState(() {
            _isPlaying = state.playing;
          });
        }
        if (completedNow) _moveQueue(forward: true);
      }),
    );
    _subscriptions.add(
      _audioPlayer.positionStream.listen((position) {
        if (mounted) setState(() => _position = position);
      }),
    );
    _subscriptions.add(
      _audioPlayer.durationStream.listen((duration) {
        if (duration != null) {
          widget.audioHandler.setCurrentItemDuration(duration);
        }
        if (mounted) setState(() => _duration = duration ?? Duration.zero);
      }),
    );
  }

  @override
  void dispose() {
    _liveSearch.dispose();
    _queryController.dispose();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    widget.audioHandler
      ..onSkipPrevious = null
      ..onSkipNext = null;
    _youtube.close();
    _musicService.close();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getStringList(_favoritesKey) ?? const [];
      final tracks = <MusicTrack>[];
      for (final entry in saved) {
        try {
          tracks.add(
            MusicTrack.fromJson(jsonDecode(entry) as Map<String, dynamic>),
          );
        } on FormatException {
          // Ignore an invalid saved entry without discarding the rest of the library.
        } on TypeError {
          // Older or damaged preference entries are not playable items.
        }
      }
      if (mounted) {
        setState(() {
          _favorites
            ..clear()
            ..addAll(tracks);
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not load your library: $error');
      }
    }
  }

  Future<void> _loadHome() async {
    try {
      final tracks = await _musicService.loadHomeSongs();
      if (mounted) {
        setState(() {
          _homeTracks = tracks;
          if (!_hasSearched) _results = tracks;
        });
      }
    } catch (error) {
      if (mounted && !_hasSearched) {
        setState(
          () => _errorMessage = 'Could not load recommendations: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingHome = false);
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _hasSearched = query.trim().isNotEmpty;
      _errorMessage = null;
      _selectedTab = 0;
      if (_hasSearched) _results = [];
    });
    _liveSearch.query(query);
  }

  void _submitSearch() {
    FocusScope.of(context).unfocus();
    _liveSearch.query(_queryController.text, immediate: true);
  }

  void _playFromList(MusicTrack track, List<MusicTrack> tracks) {
    final index = tracks.indexWhere((item) => item.id == track.id);
    if (index < 0) return;
    _playbackQueue.start(tracks, index);
    _syncMediaQueueControls(_playbackQueue);
    _completionHandled = false;
    unawaited(_play(track));
  }

  void _playLocalFromList(MusicTrack track, List<MusicTrack> tracks) {
    final index = tracks.indexWhere((item) => item.id == track.id);
    if (index < 0) return;
    _localPlaybackQueue.start(tracks, index);
    _syncMediaQueueControls(_localPlaybackQueue);
    _completionHandled = false;
    unawaited(_play(track));
  }

  void _moveQueue({required bool forward}) {
    final queue = _currentTrack?.localFilePath == null
        ? _playbackQueue
        : _localPlaybackQueue;
    final track = forward ? queue.moveNext() : queue.movePrevious();
    _syncMediaQueueControls(queue);
    if (track == null) return;
    _completionHandled = false;
    unawaited(_play(track));
  }

  PlaybackQueue<MusicTrack> get _activePlaybackQueue =>
      _currentTrack?.localFilePath == null
      ? _playbackQueue
      : _localPlaybackQueue;

  void _syncMediaQueueControls(PlaybackQueue<MusicTrack> queue) {
    widget.audioHandler.setQueueNavigation(
      canSkipPrevious: queue.canMovePrevious,
      canSkipNext: queue.canMoveNext,
    );
  }

  Future<void> _play(MusicTrack track) async {
    final requestId = ++_playRequestId;
    _completionHandled = false;
    setState(() {
      _currentTrack = track;
      _isResolvingAudio = true;
      _errorMessage = null;
      _duration = Duration.zero;
      _position = Duration.zero;
    });
    final thumbnail = highResolutionThumbnailUrl(track.thumbnail);
    widget.audioHandler.setCurrentItem(
      MediaItem(
        id: track.id,
        album: 'Ritify',
        title: track.title,
        artist: track.artistNames.isNotEmpty ? track.artistNames : 'On device',
        artUri: thumbnail == null ? null : Uri.tryParse(thumbnail),
      ),
    );
    var failureMessage = track.localFilePath == null
        ? 'Could not resolve this song'
        : 'Could not open imported audio file';
    try {
      final localFilePath = track.localFilePath;
      if (localFilePath != null) {
        final file = File(localFilePath);
        if (!await file.exists()) {
          throw const FileSystemException(
            'The imported audio file is no longer available.',
          );
        }
        if (!mounted || requestId != _playRequestId) return;
        await _audioPlayer.setAudioSource(
          audio.AudioSource.file(localFilePath),
        );
      } else {
        final stream = await _audioStreamResolver.resolve(track.id);
        if (!mounted || requestId != _playRequestId) return;
        failureMessage =
            'Could not open audio stream (container: ${stream.container}, '
            'MIME: ${stream.codec}, itag: ${stream.tag}, '
            'host: ${stream.url.host})';
        await _audioPlayer.setAudioSource(audio.AudioSource.uri(stream.url));
      }
      if (!mounted || requestId != _playRequestId) return;
      unawaited(_startAudioPlayback());
      if (track.localFilePath == null) unawaited(_prefetchNextAudioStream());
    } catch (error) {
      if (mounted && requestId == _playRequestId) {
        setState(() {
          _errorMessage = '$failureMessage: $error';
        });
      }
    } finally {
      if (mounted && requestId == _playRequestId) {
        setState(() => _isResolvingAudio = false);
      }
    }
  }

  Future<void> _prefetchNextAudioStream() async {
    final nextTrack = _playbackQueue.nextTrack;
    if (nextTrack == null || nextTrack.localFilePath != null) return;
    try {
      await _audioStreamResolver.resolve(nextTrack.id);
    } catch (error) {
      debugPrint('Could not pre-resolve the next track: $error');
    }
  }

  Future<void> _loadOfflineLibrary() async {
    try {
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final preferences = await SharedPreferences.getInstance();
      final library = LocalAudioLibrary(
        storageDirectory: documentsDirectory,
        preferences: preferences,
      );
      final tracks = library.loadTracks();
      if (mounted) {
        setState(() {
          _offlineLibrary = library;
          _localTracks = tracks;
          _isLoadingOfflineLibrary = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoadingOfflineLibrary = false;
          _errorMessage = 'Could not load offline audio: $error';
        });
      }
    }
  }

  Future<void> _importLocalFiles() async {
    try {
      final selection = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: true,
      );
      if (selection == null) return;

      final library = _offlineLibrary;
      if (library == null) {
        throw StateError('The offline library is not ready.');
      }
      if (mounted) {
        setState(() {
          _isImportingOfflineAudio = true;
          _errorMessage = null;
        });
      }

      final importedTracks = <MusicTrack>[];
      final failures = <String>[];
      for (final selectedFile in selection.files) {
        final sourcePath = selectedFile.path;
        if (sourcePath == null) {
          failures.add('${selectedFile.name}: the file could not be opened');
          continue;
        }
        try {
          importedTracks.add(
            await library.importFile(
              source: File(sourcePath),
              fileName: selectedFile.name,
            ),
          );
        } catch (error) {
          failures.add('${selectedFile.name}: $error');
        }
      }
      if (mounted) {
        setState(() {
          _localTracks.addAll(importedTracks);
          _errorMessage = failures.isEmpty
              ? null
              : 'Some files could not be imported: ${failures.join('; ')}';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not import audio files: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isImportingOfflineAudio = false);
      }
    }
  }

  Future<void> _removeLocalTrack(MusicTrack track) async {
    final library = _offlineLibrary;
    if (library == null) {
      setState(() => _errorMessage = 'The offline library is not ready.');
      return;
    }
    try {
      final wasPlaying = _currentTrack?.id == track.id;
      if (wasPlaying) await _audioPlayer.stop();
      await library.removeTrack(track);
      if (mounted) {
        setState(() {
          _localTracks.removeWhere((item) => item.id == track.id);
          _errorMessage = null;
          if (wasPlaying) {
            _currentTrack = null;
            _isPlaying = false;
            _isResolvingAudio = false;
            _position = Duration.zero;
            _duration = Duration.zero;
            _isNowPlayingOpen = false;
          }
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Could not remove offline audio: $error',
        );
      }
    }
  }

  Future<void> _startAudioPlayback() async {
    try {
      await _audioPlayer.play();
    } catch (error) {
      if (mounted) setState(() => _errorMessage = 'Playback failed: $error');
    }
  }

  Future<void> _toggleFavorite(MusicTrack track) async {
    final updated = List<MusicTrack>.of(_favorites);
    if (updated.any((item) => item.id == track.id)) {
      updated.removeWhere((item) => item.id == track.id);
    } else {
      updated.insert(0, track);
    }

    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setStringList(
        _favoritesKey,
        updated.map((item) => jsonEncode(item.toJson())).toList(),
      );
      if (!saved) throw StateError('The library could not be saved.');
      if (mounted) {
        setState(() {
          _favorites
            ..clear()
            ..addAll(updated);
          _errorMessage = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not save your library: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLibrary = _selectedTab == 1;
    final isOffline = _selectedTab == 2;
    final visibleTracks = isLibrary
        ? _favorites
        : isOffline
        ? _localTracks
        : _results;
    return PopScope<void>(
      canPop: !_isNowPlayingOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isNowPlayingOpen) {
          setState(() => _isNowPlayingOpen = false);
        }
      },
      child: Scaffold(
        appBar: _isNowPlayingOpen
            ? null
            : AppBar(
                titleSpacing: 20,
                title: const Row(
                  children: [
                    Image(
                      image: AssetImage('assets/brand/ritify_logo.png'),
                      width: 30,
                      height: 30,
                    ),
                    SizedBox(width: 10),
                    Text('Ritify'),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: _openSettings,
                    icon: const Icon(Icons.settings_rounded),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
        body: SafeArea(
          child: _isNowPlayingOpen
              ? NowPlayingView(
                  track: _currentTrack!,
                  position: _position,
                  duration: _duration,
                  isPlaying: _isPlaying,
                  isResolvingAudio: _isResolvingAudio,
                  canMovePrevious: _activePlaybackQueue.canMovePrevious,
                  canMoveNext: _activePlaybackQueue.canMoveNext,
                  onMinimize: () => setState(() => _isNowPlayingOpen = false),
                  onPrevious: () => _moveQueue(forward: false),
                  onPlayPause: () {
                    if (_isPlaying) {
                      _audioPlayer.pause();
                    } else {
                      _audioPlayer.play();
                    }
                  },
                  onNext: () => _moveQueue(forward: true),
                  onSeek: _audioPlayer.seek,
                )
              : Column(
                  children: [
                    if (!isLibrary && !isOffline) _searchBox(),
                    if (_isSearching || _isLoadingHome)
                      const LinearProgressIndicator(minHeight: 2)
                    else
                      const SizedBox(height: 2),
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Material(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onErrorContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: visibleTracks.isEmpty
                          ? _emptyState(
                              isLibrary: isLibrary,
                              isOffline: isOffline,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (isOffline)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      12,
                                      20,
                                      0,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            _isLoadingOfflineLibrary ||
                                                _isImportingOfflineAudio
                                            ? null
                                            : _importLocalFiles,
                                        icon: _isImportingOfflineAudio
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : const Icon(
                                                Icons.library_add_rounded,
                                              ),
                                        label: const Text('Import audio'),
                                      ),
                                    ),
                                  ),
                                if (!isLibrary && !isOffline && !_hasSearched)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      16,
                                      20,
                                      2,
                                    ),
                                    child: Text(
                                      'Made for you',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.headlineSmall,
                                    ),
                                  ),
                                Expanded(
                                  child: ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      16,
                                      16,
                                      20,
                                    ),
                                    itemCount: visibleTracks.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 4),
                                    itemBuilder: (context, index) {
                                      final track = visibleTracks[index];
                                      return _TrackTile(
                                        track: track,
                                        isFavorite: _favorites.any(
                                          (item) => item.id == track.id,
                                        ),
                                        isLocal: isOffline,
                                        onRemove: isOffline
                                            ? () => _removeLocalTrack(track)
                                            : null,
                                        onTap: () => isOffline
                                            ? _playLocalFromList(
                                                track,
                                                visibleTracks,
                                              )
                                            : _playFromList(
                                                track,
                                                visibleTracks,
                                              ),
                                        onFavorite: () =>
                                            _toggleFavorite(track),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                    ),
                    if (_currentTrack != null) _miniPlayer(),
                  ],
                ),
        ),
        bottomNavigationBar: _isNowPlayingOpen
            ? null
            : NavigationBar(
                selectedIndex: _selectedTab,
                onDestinationSelected: (index) {
                  setState(() {
                    _selectedTab = index;
                    _errorMessage = null;
                  });
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.search_rounded),
                    label: 'Explore',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.favorite_rounded),
                    label: 'Library',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.folder_rounded),
                    label: 'Offline',
                  ),
                ],
              ),
      ),
    );
  }

  Widget _searchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      child: TextField(
        controller: _queryController,
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
        onSubmitted: (_) => _submitSearch(),
        decoration: InputDecoration(
          hintText: 'Search songs, artists, albums',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: IconButton(
            tooltip: _queryController.text.isEmpty ? 'Search' : 'Clear search',
            onPressed: _queryController.text.isEmpty
                ? _submitSearch
                : () {
                    _queryController.clear();
                    _onSearchChanged('');
                  },
            icon: Icon(
              _queryController.text.isEmpty
                  ? Icons.arrow_forward_rounded
                  : Icons.close_rounded,
            ),
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _emptyState({required bool isLibrary, required bool isOffline}) {
    if ((!isOffline && (_isSearching || _isLoadingHome)) ||
        (isOffline && _isLoadingOfflineLibrary)) {
      return const Center(child: CircularProgressIndicator());
    }
    final icon = isOffline
        ? Icons.folder_open_rounded
        : isLibrary
        ? Icons.favorite_border_rounded
        : Icons.music_note_rounded;
    final title = isOffline
        ? 'No offline songs yet'
        : isLibrary
        ? 'Your library is ready'
        : _hasSearched
        ? 'No results'
        : 'Find your next favorite';
    final message = isOffline
        ? 'Import audio files you own to keep them available offline.'
        : isLibrary
        ? 'Save songs with the heart button and they will appear here.'
        : _hasSearched
        ? 'Try searching for a different song or artist.'
        : 'Search YouTube Music and play songs here.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 18),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (isOffline) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isImportingOfflineAudio ? null : _importLocalFiles,
                icon: const Icon(Icons.library_add_rounded),
                label: const Text('Import audio files'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _miniPlayer() {
    final track = _currentTrack!;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Slider(
            value: _duration.inMilliseconds == 0
                ? 0
                : _position.inMilliseconds
                      .clamp(0, _duration.inMilliseconds)
                      .toDouble(),
            max: _duration.inMilliseconds > 0
                ? _duration.inMilliseconds.toDouble()
                : 1,
            onChanged: _duration.inMilliseconds == 0
                ? null
                : (next) =>
                      _audioPlayer.seek(Duration(milliseconds: next.round())),
          ),
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 0, 12, 6),
            onTap: () => setState(() => _isNowPlayingOpen = true),
            leading: _Artwork(url: track.thumbnail, size: 46),
            title: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              _isResolvingAudio ? 'Loading audio…' : track.artistNames,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous song',
                  onPressed:
                      _isResolvingAudio || !_activePlaybackQueue.canMovePrevious
                      ? null
                      : () => _moveQueue(forward: false),
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: _isPlaying ? 'Pause' : 'Play',
                  onPressed: _isResolvingAudio
                      ? null
                      : () {
                          if (_isPlaying) {
                            _audioPlayer.pause();
                          } else {
                            _audioPlayer.play();
                          }
                        },
                  icon: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                ),
                IconButton(
                  tooltip: 'Next song',
                  onPressed:
                      _isResolvingAudio || !_activePlaybackQueue.canMoveNext
                      ? null
                      : () => _moveQueue(forward: true),
                  icon: const Icon(Icons.skip_next_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openSettings() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          themeMode: widget.themeMode,
          onThemeModeChanged: widget.onThemeModeChanged,
        ),
      ),
    );
  }
}

class _TrackTile extends StatelessWidget {
  const _TrackTile({
    required this.track,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
    this.isLocal = false,
    this.onRemove,
  });

  final MusicTrack track;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final bool isLocal;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: onTap,
      leading: _Artwork(url: track.thumbnail, size: 54),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        isLocal
            ? 'On device'
            : [
                if (track.artistNames.isNotEmpty) track.artistNames,
                if (track.durationLabel.isNotEmpty) track.durationLabel,
              ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: isLocal
          ? IconButton(
              tooltip: 'Remove offline audio',
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded),
            )
          : IconButton(
              tooltip: isFavorite ? 'Remove from library' : 'Add to library',
              onPressed: onFavorite,
              icon: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: isFavorite
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
            ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.url, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF303030),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.music_note_rounded),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
