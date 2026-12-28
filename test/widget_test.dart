import 'dart:convert';

import 'package:bornocode_task/app/app.dart';
import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/sync/sync_controller.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app() => ProviderScope(
  overrides: [
    appDatabaseProvider.overrideWith((ref) {
      final db = AppDatabase(NativeDatabase.memory());
      ref.onDispose(db.close);
      return db;
    }),
    syncLifecycleProvider.overrideWithValue(null),
    lastSyncedProvider.overrideWith((ref) => Stream.value(DateTime(2026))),
    myCoursesProvider.overrideWith((ref) => Stream.value(const [])),
    pendingChangesProvider.overrideWith((ref) => Stream.value(0)),
  ],
  child: const BornoLearnApp(),
);

void main() {
  testWidgets('a logged-out student sees login, with form checks', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('a saved session opens the app and the tabs work', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({
      'session': jsonEncode({
        'user': {'id': 'u', 'name': 'S', 'email': 's@x.y', 'role': 'student'},
        'accessToken': 'a',
        'refreshToken': 'r',
      }),
    });
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Start your first course'), findsOneWidget);

    await tester.tap(find.text('My Learning'));
    await tester.pumpAndSettle();
    expect(find.text('You have no courses yet'), findsOneWidget);
  });
}
