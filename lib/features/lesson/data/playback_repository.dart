import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:bornocode_task/features/downloads/domain/download_source.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlaybackRepository {
  PlaybackRepository(this._api);

  final ApiClient _api;

  Future<DownloadSource> downloadSource(String lessonId) async {
    final data =
        await _api.get('/lessons/$lessonId/playback') as Map<String, dynamic>;
    return DownloadSource(
      url: data['url'] as String,
      sizeBytes: data['sizeBytes'] as int,
      mimeType: data['mimeType'] as String,
    );
  }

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
