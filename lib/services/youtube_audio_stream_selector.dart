import 'package:youtube_explode_dart/youtube_explode_dart.dart';

AudioOnlyStreamInfo selectAndroidAudioStream(
  Iterable<AudioOnlyStreamInfo> streams,
) {
  final compatibleStreams = streams.where(
    (stream) =>
        stream.container == StreamContainer.mp4 &&
        stream.audioCodec.startsWith('mp4a.'),
  );
  if (compatibleStreams.isEmpty) {
    throw StateError('YouTube did not provide an AAC audio stream.');
  }
  return compatibleStreams.withHighestBitrate();
}
