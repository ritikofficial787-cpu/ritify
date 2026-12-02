import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/models/music_track.dart';
import 'package:metrolist_flutter/widgets/now_playing_view.dart';

void main() {
  testWidgets('shows track details and invokes playback controls', (
    tester,
  ) async {
    var playPauseCount = 0;
    var nextCount = 0;
    Duration? soughtPosition;
    const track = MusicTrack(
      id: 'song-id',
      title: 'A song title',
      artists: ['An artist'],
      thumbnail: null,
      durationLabel: '3:30',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NowPlayingView(
            track: track,
            position: const Duration(seconds: 40),
            duration: const Duration(minutes: 3, seconds: 30),
            isPlaying: false,
            isResolvingAudio: false,
            canMovePrevious: false,
            canMoveNext: true,
            onMinimize: () {},
            onPrevious: () {},
            onPlayPause: () => playPauseCount++,
            onNext: () => nextCount++,
            onSeek: (position) => soughtPosition = position,
          ),
        ),
      ),
    );

    expect(find.text('A song title'), findsOneWidget);
    expect(find.text('An artist'), findsOneWidget);
    expect(find.text('0:40'), findsOneWidget);
    expect(find.text('3:30'), findsOneWidget);

    await tester.tap(find.byTooltip('Play'));
    await tester.tap(find.byTooltip('Next song'));
    await tester.tap(find.byTooltip('Previous song'));
    await tester.pump();

    expect(playPauseCount, 1);
    expect(nextCount, 1);
    final previousButton = tester.widget<IconButton>(
      find
          .ancestor(
            of: find.byTooltip('Previous song'),
            matching: find.byType(IconButton),
          )
          .first,
    );
    expect(previousButton.onPressed, isNull);

    await tester.drag(find.byType(Slider), const Offset(80, 0));
    await tester.pump();
    expect(soughtPosition, isNotNull);
  });
}
