String? highResolutionThumbnailUrl(String? thumbnailUrl) {
  if (thumbnailUrl == null || thumbnailUrl.isEmpty) return thumbnailUrl;

  final uri = Uri.tryParse(thumbnailUrl);
  if (uri == null) return thumbnailUrl;

  final highResolutionPath = uri.path.replaceAll(
    RegExp(r'w\d+-h\d+'),
    'w544-h544',
  );
  return uri.replace(path: highResolutionPath).toString();
}
