class MusicTrack {
  const MusicTrack({
    required this.id,
    required this.title,
    required this.artists,
    required this.thumbnail,
    required this.durationLabel,
    this.localFilePath,
  });

  final String id;
  final String title;
  final List<String> artists;
  final String? thumbnail;
  final String durationLabel;
  final String? localFilePath;

  String get artistNames => artists.join(', ');

  factory MusicTrack.fromJson(Map<String, dynamic> json) {
    return MusicTrack(
      id: json['id'] as String,
      title: json['title'] as String,
      artists: (json['artists'] as List<dynamic>).cast<String>(),
      thumbnail: json['thumbnail'] as String?,
      durationLabel: json['durationLabel'] as String? ?? '',
      localFilePath: json['localFilePath'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artists': artists,
    'thumbnail': thumbnail,
    'durationLabel': durationLabel,
    if (localFilePath != null) 'localFilePath': localFilePath,
  };
}
