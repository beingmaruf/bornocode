import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:bornocode_task/features/downloads/domain/download_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bits per second of the lightest quality in an HLS master playlist.
int? lowestHlsBandwidth(String playlist) =>
    RegExp(r'[:,]BANDWIDTH=(\d+)')
        .allMatches(playlist)
        .map((m) => int.parse(m[1]!))
        .fold(null, (low, b) => low == null || b < low ? b : low);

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

  /// The one that needs the least data first, the other as a fallback. HLS can
  /// adapt to a slow connection, but only when it has a low quality to offer.
  /// The links are signed and expire, so ask again instead of storing them.
  Future<List<PlaybackSource>> sources(String lessonId) async {
    final data =
        await _api.get('/lessons/$lessonId/playback') as Map<String, dynamic>;
    final file = PlaybackSource(Uri.parse(data['url'] as String));
    final hlsUrl = data['hlsUrl'] as String?;
    if (hlsUrl == null) return [file];

    final hls = PlaybackSource(Uri.parse(hlsUrl), isHls: true);
    final lowest = await _lowestBandwidth(hlsUrl);
    final seconds = data['durationSeconds'] as int? ?? 0;
    final fileBandwidth = seconds == 0
        ? null
        : (data['sizeBytes'] as int) * 8 / seconds;
    final hlsIsLighter =
        lowest != null && (fileBandwidth == null || lowest < fileBandwidth);
    return hlsIsLighter ? [hls, file] : [file, hls];
  }

  Future<int?> _lowestBandwidth(String hlsUrl) async {
    try {
      final response = await _api.dio.get<String>(
        hlsUrl,
        options: Options(responseType: ResponseType.plain),
      );
      return lowestHlsBandwidth(response.data ?? '');
    } on DioException {
      return null;
    }
  }
}

final playbackRepositoryProvider = Provider<PlaybackRepository>(
  (ref) => PlaybackRepository(ref.watch(apiClientProvider)),
);
