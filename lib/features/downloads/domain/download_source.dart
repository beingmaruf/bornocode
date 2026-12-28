/// The file to download for a lesson. The link is signed and expires.
class DownloadSource {
  const DownloadSource({
    required this.url,
    required this.sizeBytes,
    required this.mimeType,
  });

  final String url;
  final int sizeBytes;
  final String mimeType;

  /// Players on iOS need a file extension.
  String get extension => switch (mimeType) {
    'audio/mpeg' => 'mp3',
    'audio/mp4' => 'm4a',
    _ => mimeType.split('/').last,
  };
}
