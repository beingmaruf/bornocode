import 'dart:convert';

import 'package:bornocode_task/core/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Local side of sync: the queue of student changes, and applying what the
/// server sends back. Every step is one transaction, so stopping the app at any
/// point leaves consistent data.
class SyncStore {
  SyncStore(this.db);

  static const _uuid = Uuid();

  final AppDatabase db;

  // ---- Changes made by the student -----------------------------------------

  Future<void> saveProgress(
    String lessonId, {
    required int positionSeconds,
    bool completed = false,
    DateTime? now,
  }) => db.transaction(() async {
    final time = (now ?? DateTime.now()).toUtc();
    final old = await (db.select(
      db.progressEntries,
    )..where((t) => t.lessonId.equals(lessonId))).getSingleOrNull();
    // A finished lesson stays finished when it is watched again.
    final done = completed || (old?.completed ?? false);
    await db
        .into(db.progressEntries)
        .insertOnConflictUpdate(
          ProgressEntriesCompanion.insert(
            lessonId: lessonId,
            serverId: Value(old?.serverId),
            positionSeconds: positionSeconds,
            completed: done,
            updatedAt: time,
          ),
        );
    await _enqueue('progress.upsert', 'progress:$lessonId', {
      'lessonId': lessonId,
      'positionSeconds': positionSeconds,
      if (done) 'completed': true,
      'clientUpdatedAt': time.toIso8601String(),
    });
  });

  Future<void> enroll(String courseId) => db.transaction(() async {
    await db
        .into(db.enrollments)
        .insert(
          EnrollmentsCompanion.insert(
            courseId: courseId,
            createdAt: DateTime.now().toUtc(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await _enqueue('enrollment.upsert', 'enrollment:$courseId', {
      'courseId': courseId,
    });
  });

  Future<void> setBookmark(String courseId, {required bool saved}) =>
      db.transaction(() async {
        if (saved) {
          await db
              .into(db.bookmarks)
              .insert(
                BookmarksCompanion.insert(
                  courseId: courseId,
                  createdAt: DateTime.now().toUtc(),
                ),
                mode: InsertMode.insertOrIgnore,
              );
        } else {
          await (db.delete(
            db.bookmarks,
          )..where((t) => t.courseId.equals(courseId))).go();
        }
        await _enqueue(
          saved ? 'bookmark.upsert' : 'bookmark.delete',
          'bookmark:$courseId',
          {'courseId': courseId},
        );
      });

  Future<void> saveNote({
    required String lessonId,
    required String body,
    String? id,
    int? atSeconds,
  }) => db.transaction(() async {
    final noteId = id ?? _uuid.v4();
    final old = await (db.select(
      db.notes,
    )..where((t) => t.id.equals(noteId))).getSingleOrNull();
    await db
        .into(db.notes)
        .insertOnConflictUpdate(
          NotesCompanion.insert(
            id: noteId,
            lessonId: lessonId,
            body: body,
            atSeconds: Value(atSeconds),
            rev: Value(old?.rev),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
    await _enqueue('note.upsert', 'note:$noteId', {
      'id': noteId,
      'lessonId': lessonId,
      'body': body,
      'atSeconds': atSeconds,
    }, baseRev: old?.rev);
  });

  Future<void> deleteNote(String id) => db.transaction(() async {
    await (db.delete(db.notes)..where((t) => t.id.equals(id))).go();
    await _enqueue('note.delete', 'note:$id', {'id': id});
  });

  /// Replaces an unsent change to the same record, so hours of offline watching
  /// become one upload per lesson instead of hundreds.
  Future<void> _enqueue(
    String type,
    String entityKey,
    Map<String, dynamic> data, {
    int? baseRev,
  }) async {
    await (db.delete(
      db.pendingMutations,
    )..where((t) => t.entityKey.equals(entityKey) & t.sent.not())).go();
    await db
        .into(db.pendingMutations)
        .insert(
          PendingMutationsCompanion.insert(
            mutationId: _uuid.v4(),
            type: type,
            entityKey: entityKey,
            payload: jsonEncode(data),
            baseRev: Value(baseRev),
          ),
        );
  }

  // ---- Upload --------------------------------------------------------------

  Stream<int> watchPendingCount() =>
      db.pendingMutations.count().watchSingle().distinct();

  /// Marks and returns the next changes to upload, oldest first. At most one
  /// per record: a later edit needs the revision the earlier one produces.
  Future<List<PendingMutation>> takeBatch({int limit = 50}) =>
      db.transaction(() async {
        final all = await (db.select(
          db.pendingMutations,
        )..orderBy([(t) => OrderingTerm.asc(t.seq)])).get();
        final seen = <String>{};
        final batch = all
            .where((m) => seen.add(m.entityKey))
            .take(limit)
            .toList();
        await (db.update(db.pendingMutations)
              ..where((t) => t.seq.isIn(batch.map((m) => m.seq))))
            .write(const PendingMutationsCompanion(sent: Value(true)));
        return batch;
      });

  /// Applies one push result. Returns a message when the change was refused.
  Future<String?> applyResult(PendingMutation m, Map<String, dynamic> result) =>
      db.transaction(() async {
        await (db.delete(
          db.pendingMutations,
        )..where((t) => t.seq.equals(m.seq))).go();
        final record = result['record'] as Map<String, dynamic>?;
        final entity = m.entityKey.split(':').first;
        final id = m.entityKey.substring(entity.length + 1);

        switch (result['status']) {
          case 'applied':
            if (record == null) return null;
            if (await _hasPending(m.entityKey)) {
              // A newer local edit is waiting: keep it, based on this revision.
              if (entity == 'note') {
                final rev = Value(record['rev'] as int);
                await (db.update(db.pendingMutations)..where(
                      (t) =>
                          t.entityKey.equals(m.entityKey) &
                          t.type.equals('note.upsert'),
                    ))
                    .write(PendingMutationsCompanion(baseRev: rev));
                await (db.update(db.notes)..where((t) => t.id.equals(id)))
                    .write(NotesCompanion(rev: rev));
              }
            } else {
              await _upsert(entity, record);
            }
            return null;
          case 'conflict':
            await _resolveConflict(m, entity, id, record);
            return null;
          default:
            if (!await _hasPending(m.entityKey)) {
              await _deleteLocal(entity, id);
            }
            // The server's version may be older than our cursor: read it again.
            await db
                .update(db.syncMeta)
                .write(const SyncMetaCompanion(cursor: Value(null)));
            return (result['error'] as Map?)?['message'] as String? ??
                'A change could not be saved.';
        }
      });

  /// The server's copy wins, but what the student wrote is kept as a new note.
  Future<void> _resolveConflict(
    PendingMutation m,
    String entity,
    String id,
    Map<String, dynamic>? record,
  ) async {
    final local = entity == 'note'
        ? await (db.select(
            db.notes,
          )..where((t) => t.id.equals(id))).getSingleOrNull()
        : null;
    await (db.delete(
      db.pendingMutations,
    )..where((t) => t.entityKey.equals(m.entityKey))).go();
    if (record == null) {
      await _deleteLocal(entity, id);
    } else {
      await _upsert(entity, record);
    }
    if (local != null && local.body != record?['body']) {
      await saveNote(
        lessonId: local.lessonId,
        body: local.body,
        atSeconds: local.atSeconds,
      );
    }
  }

  // ---- Download ------------------------------------------------------------

  Future<String?> cursor() async =>
      (await db.select(db.syncMeta).getSingleOrNull())?.cursor;

  Stream<DateTime?> watchLastSyncedAt() => db
      .select(db.syncMeta)
      .watchSingleOrNull()
      .map((m) => m?.lastSyncedAt)
      .distinct();

  Future<void> resetCursor() => db
      .update(db.syncMeta)
      .write(const SyncMetaCompanion(cursor: Value(null)));

  /// Stores a page of server changes together with its cursor.
  Future<void> applyPage(List<dynamic> changes, String cursor) =>
      db.transaction(() async {
        final pending = (await db.select(db.pendingMutations).get())
            .map((m) => m.entityKey)
            .toSet();
        for (final change in changes.cast<Map<String, dynamic>>()) {
          final entity = change['entity'] as String;
          final record = change['record'] as Map<String, dynamic>?;
          final deleted = change['op'] == 'delete' || record == null;
          final key = deleted
              ? await _keyForServerId(entity, change['id'] as String)
              : _keyOf(entity, record);
          // Do not overwrite what the student changed and has not uploaded.
          if (key == null || pending.contains('$entity:$key')) continue;
          if (deleted) {
            await _deleteLocal(entity, key);
          } else {
            await _upsert(entity, record);
          }
        }
        await db
            .update(db.syncMeta)
            .write(SyncMetaCompanion(cursor: Value(cursor)));
      });

  Future<void> markSynced() => db
      .update(db.syncMeta)
      .write(SyncMetaCompanion(lastSyncedAt: Value(DateTime.now().toUtc())));

  /// Prepares the database for [userId]. Data of the same student is kept, so
  /// unsent work survives an expired session; anyone else's is removed.
  Future<void> openFor(String userId) => db.transaction(() async {
    final meta = await db.select(db.syncMeta).getSingleOrNull();
    if (meta?.ownerId == userId) return;
    await db.clearAll();
    await db
        .into(db.syncMeta)
        .insert(SyncMetaCompanion.insert(ownerId: userId));
  });

  // ---- Helpers -------------------------------------------------------------

  Future<bool> _hasPending(String entityKey) async =>
      (await (db.select(db.pendingMutations)
                ..where((t) => t.entityKey.equals(entityKey))
                ..limit(1))
              .get())
          .isNotEmpty;

  String _keyOf(String entity, Map<String, dynamic> r) => switch (entity) {
    'enrollment' || 'bookmark' => r['courseId'],
    'progress' => r['lessonId'],
    _ => r['id'],
  } as String;

  Future<String?> _keyForServerId(String entity, String id) async =>
      switch (entity) {
        'enrollment' => (await (db.select(
          db.enrollments,
        )..where((t) => t.serverId.equals(id))).getSingleOrNull())?.courseId,
        'bookmark' => (await (db.select(
          db.bookmarks,
        )..where((t) => t.serverId.equals(id))).getSingleOrNull())?.courseId,
        'progress' => (await (db.select(
          db.progressEntries,
        )..where((t) => t.serverId.equals(id))).getSingleOrNull())?.lessonId,
        _ => id,
      };

  Future<void> _upsert(String entity, Map<String, dynamic> r) async {
    DateTime date(String key) => DateTime.parse(r[key] as String);
    switch (entity) {
      case 'course':
        await db
            .into(db.courses)
            .insertOnConflictUpdate(
              CoursesCompanion.insert(
                id: r['id'] as String,
                title: r['title'] as String,
                description: r['description'] as String? ?? '',
                category: r['category'] as String,
                level: r['level'] as String,
                status: r['status'] as String,
                thumbnailUrl: Value(r['thumbnailUrl'] as String?),
                instructorName: r['instructorName'] as String? ?? '',
                lessonCount: r['lessonCount'] as int,
                price: r['price'] as int,
                ratingAverage: Value((r['ratingAverage'] as num?)?.toDouble()),
                ratingCount: r['ratingCount'] as int? ?? 0,
              ),
            );
      case 'lesson':
        await db
            .into(db.lessons)
            .insertOnConflictUpdate(
              LessonsCompanion.insert(
                id: r['id'] as String,
                courseId: r['courseId'] as String,
                title: r['title'] as String,
                type: r['type'] as String,
                content: Value(r['content'] as String?),
                mediaId: Value(r['mediaId'] as String?),
                durationSeconds: Value(r['durationSeconds'] as int?),
                position: r['position'] as int,
                isPreview: r['isPreview'] as bool,
                isLocked: r['isLocked'] as bool,
              ),
            );
      case 'enrollment':
        await db
            .into(db.enrollments)
            .insertOnConflictUpdate(
              EnrollmentsCompanion.insert(
                courseId: r['courseId'] as String,
                serverId: Value(r['id'] as String),
                createdAt: date('createdAt'),
              ),
            );
      case 'bookmark':
        await db
            .into(db.bookmarks)
            .insertOnConflictUpdate(
              BookmarksCompanion.insert(
                courseId: r['courseId'] as String,
                serverId: Value(r['id'] as String),
                createdAt: date('createdAt'),
              ),
            );
      case 'progress':
        await db
            .into(db.progressEntries)
            .insertOnConflictUpdate(
              ProgressEntriesCompanion.insert(
                lessonId: r['lessonId'] as String,
                serverId: Value(r['id'] as String),
                positionSeconds: r['positionSeconds'] as int,
                completed: r['status'] == 'completed',
                updatedAt: date('clientUpdatedAt'),
              ),
            );
      case 'note':
        await db
            .into(db.notes)
            .insertOnConflictUpdate(
              NotesCompanion.insert(
                id: r['id'] as String,
                lessonId: r['lessonId'] as String,
                body: r['body'] as String,
                atSeconds: Value(r['atSeconds'] as int?),
                rev: Value(r['rev'] as int),
                updatedAt: date('updatedAt'),
              ),
            );
    }
  }

  Future<void> _deleteLocal(String entity, String key) async {
    switch (entity) {
      case 'course':
        await (db.delete(db.courses)..where((t) => t.id.equals(key))).go();
      case 'lesson':
        await (db.delete(db.lessons)..where((t) => t.id.equals(key))).go();
      case 'enrollment':
        await (db.delete(
          db.enrollments,
        )..where((t) => t.courseId.equals(key))).go();
      case 'bookmark':
        await (db.delete(
          db.bookmarks,
        )..where((t) => t.courseId.equals(key))).go();
      case 'progress':
        await (db.delete(
          db.progressEntries,
        )..where((t) => t.lessonId.equals(key))).go();
      case 'note':
        await (db.delete(db.notes)..where((t) => t.id.equals(key))).go();
    }
  }
}

final syncStoreProvider = Provider<SyncStore>(
  (ref) => SyncStore(ref.watch(appDatabaseProvider)),
);
