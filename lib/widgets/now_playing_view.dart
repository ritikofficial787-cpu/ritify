import 'package:flutter/material.dart';

import '../models/music_track.dart';
import '../services/thumbnail_resolution.dart';

class NowPlayingView extends StatelessWidget {
  const NowPlayingView({
    required this.track,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.isResolvingAudio,
    required this.canMovePrevious,
    required this.canMoveNext,
    required this.onMinimize,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
    required this.onSeek,
    super.key,
  });

  final MusicTrack track;
  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final bool isResolvingAudio;
  final bool canMovePrevious;
  final bool canMoveNext;
  final VoidCallback onMinimize;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final maxMilliseconds = duration.inMilliseconds;
    final currentMilliseconds = maxMilliseconds == 0
        ? 0.0
        : position.inMilliseconds.clamp(0, maxMilliseconds).toDouble();
    final sliderMax = maxMilliseconds > 0 ? maxMilliseconds.toDouble() : 1.0;
    final colors = Theme.of(context).colorScheme;
    final artistLabel = track.artistNames.isNotEmpty
        ? track.artistNames
        : track.localFilePath != null
        ? 'On device'
        : '';

    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Minimize player',
                    onPressed: onMinimize,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  const Expanded(
                    child: Text(
                      'Now playing',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: _PlayerArtwork(
                        url: highResolutionThumbnailUrl(track.thumbnail),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        artistLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Slider(
              value: currentMilliseconds,
              max: sliderMax,
              activeColor: colors.primary,
              onChanged: maxMilliseconds == 0 || isResolvingAudio
                  ? null
                  : (value) => onSeek(Duration(milliseconds: value.round())),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_formatDuration(position)),
                  Text(_formatDuration(duration)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 80,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous song',
                    onPressed: canMovePrevious && !isResolvingAudio
                        ? onPrevious
                        : null,
                    iconSize: 36,
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  const SizedBox(width: 24),
                  IconButton.filledTonal(
                    tooltip: isPlaying ? 'Pause' : 'Play',
                    onPressed: isResolvingAudio ? null : onPlayPause,
                    iconSize: 38,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(68, 68),
                    ),
                    icon: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  const SizedBox(width: 24),
                  IconButton(
                    tooltip: 'Next song',
                    onPressed: canMoveNext && !isResolvingAudio ? onNext : null,
                    iconSize: 36,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerArtwork extends StatelessWidget {
  const _PlayerArtwork({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(20));
    final fallback = Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: radius,
      ),
      child: const Center(child: Icon(Icons.music_note_rounded, size: 72)),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        url!,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
