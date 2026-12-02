import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart' as audio;

class RitifyAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  RitifyAudioHandler(this.player) {
    player.playbackEventStream.listen(_publishPlaybackState);
    player.playerStateStream.listen(
      (_) => _publishPlaybackState(player.playbackEvent),
    );
  }

  final audio.AudioPlayer player;
  Future<void> Function()? onSkipPrevious;
  Future<void> Function()? onSkipNext;
  bool _canSkipPrevious = false;
  bool _canSkipNext = false;
  MediaItem? _currentItem;

  void setCurrentItem(MediaItem item) {
    _currentItem = item;
    mediaItem.add(item);
    queue.add([item]);
    _publishPlaybackState(player.playbackEvent);
  }

  void setCurrentItemDuration(Duration duration) {
    final item = _currentItem;
    if (item == null || item.duration == duration) return;
    final updatedItem = item.copyWith(duration: duration);
    _currentItem = updatedItem;
    mediaItem.add(updatedItem);
    queue.add([updatedItem]);
  }

  void setQueueNavigation({
    required bool canSkipPrevious,
    required bool canSkipNext,
  }) {
    _canSkipPrevious = canSkipPrevious;
    _canSkipNext = canSkipNext;
    _publishPlaybackState(player.playbackEvent);
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToPrevious() async {
    await onSkipPrevious?.call();
  }

  @override
  Future<void> skipToNext() async {
    await onSkipNext?.call();
  }

  @override
  Future<void> stop() => player.stop();

  void _publishPlaybackState(audio.PlaybackEvent event) {
    final controls = <MediaControl>[
      if (_canSkipPrevious) MediaControl.skipToPrevious,
      if (player.playing) MediaControl.pause else MediaControl.play,
      if (_canSkipNext) MediaControl.skipToNext,
    ];
    playbackState.add(
      PlaybackState(
        controls: controls,
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: List.generate(
          controls.length,
          (index) => index,
        ),
        processingState: switch (player.processingState) {
          audio.ProcessingState.idle => AudioProcessingState.idle,
          audio.ProcessingState.loading => AudioProcessingState.loading,
          audio.ProcessingState.buffering => AudioProcessingState.buffering,
          audio.ProcessingState.ready => AudioProcessingState.ready,
          audio.ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: player.playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: event.currentIndex,
      ),
    );
  }
}
