import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

/// Where a lesson's media can be played from right now.
class PlaybackSource {
  const PlaybackSource(this.uri, {this.isHls = false});

  final Uri uri;
  final bool isHls;
}

class PlaybackRepository {
  PlaybackRepository(this._api);

  final ApiClient _api;

  /// Best first: HLS adapts to a slow connection, the plain file is a fallback.
  /// The links are signed and expire, so ask again instead of storing them.
  Future<List<PlaybackSource>> sources(String lessonId) async {
    final data =
        await _api.get('/lessons/$lessonId/playback') as Map<String, dynamic>;
    final hls = data['hlsUrl'] as String?;
    return [
      if (hls != null) PlaybackSource(Uri.parse(hls), isHls: true),
      PlaybackSource(Uri.parse(data['url'] as String)),
    ];
  }
}

final playbackRepositoryProvider = Provider<PlaybackRepository>(
  (ref) => PlaybackRepository(ref.watch(apiClientProvider)),
);
