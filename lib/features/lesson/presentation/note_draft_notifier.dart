import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Text being written in the note editor, starting from the saved note.
class NoteDraftNotifier extends Notifier<String> {
  NoteDraftNotifier(this.initial);

  final String initial;

  @override
  String build() => initial;

  void update(String value) => state = value;
}

final noteDraftProvider = NotifierProvider.autoDispose
    .family<NoteDraftNotifier, String, String>(NoteDraftNotifier.new);
