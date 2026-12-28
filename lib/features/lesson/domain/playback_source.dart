/// Where a lesson's media can be played from right now.
class PlaybackSource {
  const PlaybackSource(this.uri, {this.isHls = false});

  final Uri uri;
  final bool isHls;
}
