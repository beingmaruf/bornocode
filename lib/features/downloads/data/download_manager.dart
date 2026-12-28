import 'dart:async';
import 'dart:io';

import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/downloads/domain/download_source.dart';
import 'package:bornocode_task/features/downloads/domain/download_state.dart';
import 'package:bornocode_task/features/lesson/data/playback_repository.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Downloads lessons one at a time, which finishes something sooner on a slow
/// connection. An interrupted file continues from where it stopped.
class DownloadManager {
  DownloadManager({
    required this._db,
    required this._dio,
    required this._source,
    required this._directory,
    this.retryDelay = const Duration(seconds: 30),
  });

  final AppDatabase _db;
  final Dio _dio;
  final Future<DownloadSource> Function(String lessonId) _source;
  final Future<Directory> Function() _directory;

  final Duration retryDelay;

  Future<void>? _running;
  CancelToken? _cancel;
  String? _currentId;
  Timer? _retry;
  bool _active = false;
  bool _again = false;

  /// Adds lessons to the queue. Also retries the ones that failed.
  Future<void> add(Iterable<String> lessonIds) async {
    await _db.transaction(() async {
      for (final id in lessonIds) {
        await _db
            .into(_db.downloads)
            .insert(
              DownloadsCompanion.insert(
                lessonId: id,
                state: DownloadState.queued,
                createdAt: DateTime.now().toUtc(),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await (_db.update(_db.downloads)..where(
            (t) =>
                t.lessonId.isIn(lessonIds) &
                t.state.equalsValue(DownloadState.failed),
          ))
          .write(const DownloadsCompanion(state: Value(DownloadState.queued)));
    });
    unawaited(resume());
  }

  /// Continues the queue, for example when the connection is back.
  Future<void> resume() {
    _active = true;
    _retry?.cancel();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _run().whenComplete(() => _running = null);
  }

  /// Stops without losing what was received so far.
  Future<void> pause() async {
    _active = false;
    _retry?.cancel();
    _cancel?.cancel();
    await _running;
  }

  Future<void> remove(String lessonId) async {
    await (_db.delete(
      _db.downloads,
    )..where((t) => t.lessonId.equals(lessonId))).go();
    if (_currentId == lessonId) {
      _cancel?.cancel();
      _again = true;
      await _running;
    }
    await _deleteUnknownFiles();
  }

  Future<void> removeAll() async {
    await pause();
    await _db.delete(_db.downloads).go();
    await _deleteUnknownFiles();
  }

  /// The finished file of a lesson, or null when it must be streamed.
  Future<File?> file(String lessonId) async {
    final row = await _row(lessonId);
    if (row?.fileName == null) return null;
    final file = File(p.join((await _directory()).path, row!.fileName));
    return await file.exists() ? file : null;
  }

  Future<Download?> _row(String lessonId) => (_db.select(
    _db.downloads,
  )..where((t) => t.lessonId.equals(lessonId))).getSingleOrNull();

  Future<void> _run() async {
    await _deleteUnknownFiles();
    do {
      _again = false;
      while (_active) {
        final next =
            await (_db.select(_db.downloads)
                  ..where(
                    (t) => t.state.isInValues([
                      DownloadState.queued,
                      DownloadState.downloading,
                    ]),
                  )
                  ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
                  ..limit(1))
                .getSingleOrNull();
        if (next == null) break;
        if (!await _download(next.lessonId)) {
          // A weak connection can fail without the phone noticing a change.
          if (_active) _retry = Timer(retryDelay, resume);
          break;
        }
      }
    } while (_again && _active);
  }

  /// Returns false when the queue should wait for a connection.
  Future<bool> _download(String id) async {
    _currentId = id;
    final cancel = _cancel = CancelToken();
    try {
      await _set(id, DownloadState.downloading);
      final source = await _source(id);
      final folder = await _directory();
      final part = File(p.join(folder.path, '$id.part'));
      await _fetch(id, source, part, cancel);
      final name = '$id.${source.extension}';
      await part.rename(p.join(folder.path, name));
      await (_db.update(
        _db.downloads,
      )..where((t) => t.lessonId.equals(id))).write(
        DownloadsCompanion(
          state: const Value(DownloadState.done),
          fileName: Value(name),
          receivedBytes: Value(source.sizeBytes),
        ),
      );
      return true;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) return true;
      return _failed(id, ApiException.fromDio(e));
    } on ApiException catch (e) {
      return _failed(id, e);
    } on HttpException {
      // The connection dropped in the middle of the file.
      await _set(id, DownloadState.queued);
      return false;
    } catch (e) {
      // For example a full disk.
      debugPrint('Download failed: $e');
      await _set(id, DownloadState.failed);
      return true;
    } finally {
      _currentId = null;
    }
  }

  Future<bool> _failed(String id, ApiException e) async {
    // No answer from the server at all is also a connection problem.
    final canRetry = e.isRetryable || e.statusCode == null;
    await _set(id, canRetry ? DownloadState.queued : DownloadState.failed);
    return !canRetry;
  }

  Future<void> _fetch(
    String id,
    DownloadSource source,
    File part,
    CancelToken cancel,
  ) async {
    var received = await part.exists() ? await part.length() : 0;
    if (received > source.sizeBytes) {
      await part.delete();
      received = 0;
    }
    if (received < source.sizeBytes) {
      final response = await _dio.get<ResponseBody>(
        source.url,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          headers: {if (received > 0) 'Range': 'bytes=$received-'},
        ),
      );
      // Without 206 the server is sending the file from the beginning.
      final continues = response.statusCode == 206;
      if (!continues) received = 0;
      final output = await part.open(
        mode: continues ? FileMode.append : FileMode.write,
      );
      final sinceUpdate = Stopwatch()..start();
      try {
        await _progress(id, received, source.sizeBytes);
        await for (final chunk in response.data!.stream) {
          await output.writeFrom(chunk);
          received += chunk.length;
          if (sinceUpdate.elapsedMilliseconds > 400) {
            sinceUpdate.reset();
            await _progress(id, received, source.sizeBytes);
          }
        }
      } finally {
        await output.close();
      }
    }
    if (received != source.sizeBytes) {
      throw HttpException('Got $received of ${source.sizeBytes} bytes');
    }
  }

  Future<void> _progress(String id, int received, int total) =>
      (_db.update(_db.downloads)..where((t) => t.lessonId.equals(id))).write(
        DownloadsCompanion(
          receivedBytes: Value(received),
          totalBytes: Value(total),
        ),
      );

  Future<void> _set(String id, DownloadState state) =>
      (_db.update(_db.downloads)..where((t) => t.lessonId.equals(id))).write(
        DownloadsCompanion(state: Value(state)),
      );

  /// Frees the space of removed downloads, including those of another student.
  Future<void> _deleteUnknownFiles() async {
    final known = {
      for (final d in await _db.select(_db.downloads).get()) d.lessonId,
    };
    await for (final file in (await _directory()).list()) {
      if (!known.contains(p.basenameWithoutExtension(file.path))) {
        await file.delete();
      }
    }
  }
}

final downloadManagerProvider = Provider<DownloadManager>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      // The longest silence between two pieces, not the whole download.
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  final manager = DownloadManager(
    db: ref.watch(appDatabaseProvider),
    dio: dio,
    source: ref.watch(playbackRepositoryProvider).downloadSource,
    directory: () async => Directory(
      p.join((await getApplicationSupportDirectory()).path, 'downloads'),
    ).create(recursive: true),
  );
  ref.onDispose(() async {
    await manager.pause();
    dio.close();
  });
  return manager;
});
