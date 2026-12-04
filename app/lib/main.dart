import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/key_screen.dart';
import 'ui/sounder_type.dart';

/// Starts Sounder with the Key_Screen as its only screen, with Inter as the
/// theme font. REQ-KEY-6, REQ-FONT-2.
void main() => runApp(
  ProviderScope(
    child: MaterialApp(
      title: 'Sounder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: SounderType.sans),
      home: const KeyScreen(),
    ),
  ),
);
