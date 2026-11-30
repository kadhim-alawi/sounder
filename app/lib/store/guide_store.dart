import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the visitor closed the Guide_Panel with Skip guide or
/// Close (Guide_Seen).
///
/// Both methods may throw. Callers treat a failed read as "not seen" and
/// ignore a failed write (REQ-GUIDE-2, REQ-GUIDE-4).
abstract interface class GuideStore {
  /// Whether Guide_Seen is stored (REQ-GUIDE-1, REQ-GUIDE-2). May throw.
  Future<bool> isSeen();

  /// Stores Guide_Seen after Skip guide or Close (REQ-GUIDE-3,
  /// REQ-GUIDE-4). May throw.
  Future<void> markSeen();
}

/// [GuideStore] in browser storage through [SharedPreferencesAsync].
///
/// Stores one entry only: [seenKey] with the value `true`, under a key
/// separate from the Notice_Acceptance. It never receives a Sentence, a
/// Candidate or typed text (REQ-GUIDE-5). Any storage error, including a
/// missing platform implementation, surfaces from [isSeen] or [markSeen]
/// rather than from the constructor, so the caller can handle it
/// (REQ-GUIDE-2, REQ-GUIDE-4).
final class SharedPreferencesGuideStore implements GuideStore {
  /// Creates a store. [preferences] is created on first use when omitted.
  /// REQ-GUIDE-5.
  SharedPreferencesGuideStore({this._preferences});

  /// The storage key of Guide_Seen, separate from
  /// `SharedPreferencesNoticeStore.acceptedKey` (REQ-GUIDE-5).
  static const String seenKey = 'sounder.guide_seen';

  SharedPreferencesAsync? _preferences;

  // The SharedPreferencesAsync constructor throws a StateError when no
  // platform implementation is registered, so it is created inside the
  // methods that are allowed to throw (REQ-GUIDE-2, REQ-GUIDE-4).
  SharedPreferencesAsync get _prefs =>
      _preferences ??= SharedPreferencesAsync();

  /// Returns `true` only when [seenKey] holds `true` (REQ-GUIDE-1,
  /// REQ-GUIDE-2). May throw.
  @override
  Future<bool> isSeen() async => (await _prefs.getBool(seenKey)) ?? false;

  /// Writes [seenKey] = `true` and nothing else (REQ-GUIDE-3, REQ-GUIDE-5).
  /// May throw.
  @override
  Future<void> markSeen() async => _prefs.setBool(seenKey, true);
}
