/// Test-only mock of the Guide_Store. It lives only under `app/test/`, its
/// name begins with `Mock`, it touches no storage and logs nothing.
/// REQ-GUIDETEST-5.
library;

import 'package:sounder/store/guide_store.dart';

/// A [GuideStore] with a settable stored value that can be made to throw on
/// read, on write, or both. REQ-GUIDE-2, REQ-GUIDE-4, REQ-GUIDETEST-5.
final class MockGuideStore implements GuideStore {
  /// Creates a store holding [seen]. REQ-GUIDE-1, REQ-GUIDETEST-5.
  MockGuideStore({
    this.seen = false,
    this.throwOnRead = false,
    this.throwOnWrite = false,
  });

  /// The stored Guide_Seen. [markSeen] sets it to `true` unless
  /// [throwOnWrite] is set. REQ-GUIDE-1, REQ-GUIDE-3.
  bool seen;

  /// When `true`, [isSeen] throws. REQ-GUIDE-2.
  bool throwOnRead;

  /// When `true`, [markSeen] throws and stores nothing. REQ-GUIDE-4.
  bool throwOnWrite;

  /// How many times [isSeen] was called. REQ-GUIDE-1.
  int readCalls = 0;

  /// How many times [markSeen] was called. REQ-GUIDE-3, REQ-GUIDE-6.
  int markSeenCalls = 0;

  /// Returns [seen], or throws a [StateError] when [throwOnRead] is set.
  /// REQ-GUIDE-1, REQ-GUIDE-2.
  @override
  Future<bool> isSeen() async {
    readCalls++;
    if (throwOnRead) throw StateError('MockGuideStore read failure');
    return seen;
  }

  /// Stores `true`, or throws a [StateError] when [throwOnWrite] is set.
  /// REQ-GUIDE-3, REQ-GUIDE-4.
  @override
  Future<void> markSeen() async {
    markSeenCalls++;
    if (throwOnWrite) throw StateError('MockGuideStore write failure');
    seen = true;
  }
}
