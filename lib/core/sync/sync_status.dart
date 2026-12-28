import 'package:bornocode_task/core/sync/sync_phase.dart';

class SyncStatus {
  const SyncStatus(this.phase, {this.message});

  final SyncPhase phase;

  /// Why the last run failed, in words for the student.
  final String? message;
}
