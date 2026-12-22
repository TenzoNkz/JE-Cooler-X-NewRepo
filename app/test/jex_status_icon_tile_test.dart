import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/jex_animated_glyph.dart';

void main() {
  for (final lightTheme in <bool>[false, true]) {
    testWidgets(
      'JEX Signal frame keeps centered geometry and proportional outline in ${lightTheme ? 'light' : 'dark'} mode',
      (tester) async {
        const accent = Color(0xFF4D8CFF);
        const tileKey = ValueKey<String>('signal-frame');
        const glyphKey = ValueKey<String>('signal-glyph');
        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme ? ThemeData.light() : ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: JexStatusIconTile(
                  key: tileKey,
                  size: 38,
                  accent: accent,
                  lightTheme: lightTheme,
                  child: const SizedBox(key: glyphKey, width: 26, height: 26),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 240));
        expect(tester.getSize(find.byKey(tileKey)), const Size(38, 38));
        expect(
          tester.getCenter(find.byKey(glyphKey)).dx,
          closeTo(tester.getCenter(find.byKey(tileKey)).dx, .01),
        );
        expect(
          tester.getCenter(find.byKey(glyphKey)).dy,
          closeTo(tester.getCenter(find.byKey(tileKey)).dy, .01),
        );
        final frame = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byKey(tileKey),
            matching: find.byType(AnimatedContainer),
          ),
        );
        final decoration = frame.decoration! as BoxDecoration;
        final radius = decoration.borderRadius! as BorderRadius;
        expect(radius.topLeft.x, closeTo(10.64, .001));
        expect(
          (decoration.border! as Border).top.color,
          accent.withValues(alpha: lightTheme ? .26 : .34),
        );
        expect(decoration.gradient, isA<LinearGradient>());
      },
    );
  }

  testWidgets('JEX Signal frame scales the same geometry to control rows', (
    tester,
  ) async {
    const key = ValueKey<String>('control-signal-frame');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: JexStatusIconTile(
              key: key,
              size: 42,
              accent: const Color(0xFF38E3AD),
              lightTheme: false,
              child: const Icon(Icons.ac_unit, size: 22),
            ),
          ),
        ),
      ),
    );
    final frame = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final decoration = frame.decoration! as BoxDecoration;
    expect(tester.getSize(find.byKey(key)), const Size(42, 42));
    final radius = decoration.borderRadius! as BorderRadius;
    expect(radius.topLeft.x, closeTo(11.76, .001));
  });
}
