// First visit with empty browser storage (REQ-GUIDE-1). Unlike
// guide_panel_test.dart, the Guide_Store is not overridden: the Key_Screen
// uses the production SharedPreferencesGuideStore, backed by an empty
// in-memory SharedPreferencesAsync platform that stands in for a browser
// with nothing stored. The notice store, Expansion_Client and
// Speech_Service are mocks; nothing is sent or spoken. No pumpAndSettle,
// because the Frame_Ticker schedules a frame every vsync (key-screen D4).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sounder/store/guide_store.dart';
import 'package:sounder/ui/guide_panel.dart';
import 'package:sounder/ui/key_screen.dart';
import 'package:sounder/ui/key_screen_controller.dart';

import 'support/expansion_mocks.dart';
import 'support/manual_time_base.dart';
import 'support/mock_speech_service.dart';

void main() {
  testWidgets(
    'REQ-GUIDE-1: with empty browser storage the real Guide_Store reports '
    'not seen and the Guide_Panel is shown at startup',
    (tester) async {
      final storage = InMemorySharedPreferencesAsync.empty();
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance = storage;
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1024, 1600);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            timeBaseProvider.overrideWithValue(ManualTimeBase(1000000)),
            speechServiceProvider.overrideWithValue(MockSpeechService()),
            expansionClientProvider.overrideWithValue(MockExpansionClient()),
            noticeStoreProvider.overrideWithValue(
              MockNoticeStore(accepted: true),
            ),
          ],
          child: const MaterialApp(home: KeyScreen()),
        ),
      );
      // Frames so the Guide_Seen read has finished and been rebuilt.
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 17));
      }

      final container = ProviderScope.containerOf(
        tester.element(find.byType(KeyScreen)),
      );
      expect(
        container.read(guideStoreProvider),
        isA<SharedPreferencesGuideStore>(),
      );
      expect(find.byType(GuidePanel), findsOneWidget);
      // Showing the guide writes nothing; storage stays empty.
      expect(
        await storage.getKeys(
          const GetPreferencesParameters(filter: PreferencesFilters()),
          const SharedPreferencesOptions(),
        ),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
