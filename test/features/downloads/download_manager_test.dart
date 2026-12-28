import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/features/downloads/data/download_manager.dart';
import 'package:bornocode_task/features/downloads/domain/download_source.dart';
import 'package:bornocode_task/features/downloads/domain/download_state.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final _content = Uint8List.fromList(List.generate(1000, (i) => i % 251));

/// Serves [_content] with Range support, and can drop the connection.
class _FileServer implements HttpClientAdapter {
  int? dropAfter;
  final ranges = <String?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final range = options.headers['Range'] as String?;
    ranges.add(range);
    final from = range == null ? 0 : int.parse(range.split(RegExp('[=-]'))[1]);
    final end = dropAfter ?? _content.length;
    dropAfter = null;
    return ResponseBody(
      Stream.value(Uint8List.sublistView(_content, from, end)),
      range == null ? 200 : 206,
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late AppDatabase db;
  late Directory folder;
  late _FileServer server;
  late DownloadManager manager;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    folder = await Directory.systemTemp.createTemp('downloads_test');
    server = _FileServer();
    manager = DownloadManager(
      db: db,
      dio: Dio()..httpClientAdapter = server,
      source: (_) async => const DownloadSource(
        url: 'https://host/file',
        sizeBytes: 1000,
        mimeType: 'video/mp4',
      ),
      directory: () async => folder,
      retryDelay: const Duration(milliseconds: 20),
    );
  });

  tearDown(() async {
    await manager.pause();
    await db.close();
    await folder.delete(recursive: true);
  });

  test('an interrupted download continues instead of starting over', () async {
    server.dropAfter = 400;
    await manager.add(['l1']);
    // Nothing calls resume: the manager tries again by itself.
    await (db.select(db.downloads)
          ..where((t) => t.state.equalsValue(DownloadState.done)))
        .watchSingleOrNull()
        .firstWhere((row) => row != null)
        .timeout(const Duration(seconds: 5));
    expect(server.ranges, [null, 'bytes=400-']);
    final file = await manager.file('l1');
    expect(await file!.readAsBytes(), _content);
    final row = await db.select(db.downloads).getSingle();
    expect(row.state, DownloadState.done);
  });

  test('several lessons download, and removing one frees its file', () async {
    await manager.add(['l1', 'l2']);
    await manager.resume();
    expect(folder.listSync(), hasLength(2));
    await manager.remove('l1');
    expect(await manager.file('l1'), isNull);
    expect(await manager.file('l2'), isNotNull);
    expect(folder.listSync(), hasLength(1));
  });

  test('files without a download entry are cleaned up', () async {
    await File('${folder.path}/old.mp4').writeAsString('x');
    await manager.resume();
    expect(folder.listSync(), isEmpty);
  });
}
