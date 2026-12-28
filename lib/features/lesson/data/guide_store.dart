import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers which explanations were already shown on this phone.
class GuideStore {
  final _preferences = SharedPreferencesAsync();

  Future<bool> isSeen(String guide) async =>
      await _preferences.getBool('guide_$guide') ?? false;

  Future<void> markSeen(String guide) =>
      _preferences.setBool('guide_$guide', true);
}

final guideStoreProvider = Provider((ref) => GuideStore());
