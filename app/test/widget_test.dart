import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/app_security.dart';
import 'package:jexfyz_cooler/app_settings.dart';
import 'package:jexfyz_cooler/dashboard_display_menu.dart';
import 'package:jexfyz_cooler/dashboard_shared_components.dart';
import 'package:jexfyz_cooler/floating_monitor.dart';
import 'package:jexfyz_cooler/home_notify.dart';
import 'package:jexfyz_cooler/jex_animated_glyph.dart';
import 'package:jexfyz_cooler/jex_animated_icon.dart';
import 'package:jexfyz_cooler/jex_icon_spec.dart';
import 'package:jexfyz_cooler/jex_design_tokens.dart';
import 'package:jexfyz_cooler/led_controls.dart';
import 'package:jexfyz_cooler/main.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'support/source_contract_helpers.dart';

// AI-MEMORY / TEST CONTRACT
// This file validates deterministic UI helpers, localization contracts, and pure parsing rules.
// It does not prove BLE, Android OEM permission behavior, overlay compositing, OTA transport,
// or physical firmware behavior.
// Localization contract under test: English/Indonesia names stay stable; ON/OFF becomes
// HIDUP/MATI only in Indonesia. BLE protocol tokens remain English machine identifiers.
// AI TEST MEMORY:
// These tests validate UI rendering and pure helper/parsing rules only.
// They do not prove BLE, OTA, or physical hardware runtime.

void main() {
  testWidgets(
    'Dashboard toggle keeps its visual pill and exposes a 48dp accessible target',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final changedValues = <bool>[];
        const toggleKey = ValueKey<String>('dashboard-toggle-accessibility');

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: JexDashboardToggle(
                  key: toggleKey,
                  semanticLabel: 'Peltier',
                  value: true,
                  enabled: true,
                  accent: Color(0xFF16A8D5),
                  onChanged: (next) async {
                    changedValues.add(next);
                  },
                ),
              ),
            ),
          ),
        );

        final target = find.byKey(toggleKey);
        expect(target, findsOneWidget);
        expect(tester.getSize(target), const Size(54, 48));
        final visualPill = find.descendant(
          of: target,
          matching: find.byType(AnimatedContainer),
        );
        expect(visualPill, findsOneWidget);
        expect(tester.getSize(visualPill), const Size(54, 32));

        final data = tester.getSemantics(target).getSemanticsData();
        expect(data.label, 'Peltier');
        expect(data.hasFlag(ui.SemanticsFlag.hasToggledState), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.isToggled), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.hasEnabledState), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.isEnabled), isTrue);
        expect(data.hasAction(ui.SemanticsAction.tap), isTrue);

        // Tap the 8 dp hit-area extension above the visual 32 dp pill.
        await tester.tapAt(tester.getTopLeft(target) + const Offset(27, 2));
        await tester.pump();
        expect(changedValues, <bool>[false]);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Dashboard toggle keeps unavailable hardware state unknown and disabled',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final changedValues = <bool>[];
        const toggleKey = ValueKey<String>('dashboard-toggle-unknown');

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: JexDashboardToggle(
                  key: toggleKey,
                  semanticLabel: 'Fan',
                  value: true,
                  enabled: true,
                  stateKnown: false,
                  accent: Color(0xFF16A8D5),
                  onChanged: (next) async {
                    changedValues.add(next);
                  },
                ),
              ),
            ),
          ),
        );

        final target = find.byKey(toggleKey);
        expect(target, findsOneWidget);
        final data = tester.getSemantics(target).getSemanticsData();
        expect(data.label, 'Fan');
        expect(data.hasFlag(ui.SemanticsFlag.hasToggledState), isFalse);
        expect(data.hasFlag(ui.SemanticsFlag.hasEnabledState), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.isEnabled), isFalse);
        expect(data.hasAction(ui.SemanticsAction.tap), isFalse);

        await tester.tapAt(tester.getCenter(target));
        await tester.pump();
        expect(changedValues, isEmpty);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Adaptive profile choice exposes selected and disabled states to semantics',
    (tester) async {
      final semantics = tester.ensureSemantics();
      var tapCount = 0;
      const choiceKey = ValueKey<String>('adaptive-profile-choice');

      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: JexAdaptiveProfileChoice(
                  key: choiceKey,
                  title: 'Hotside Protection',
                  icon: PhosphorIconsRegular.thermometer,
                  selected: true,
                  locked: false,
                  enabled: true,
                  onTap: () => tapCount++,
                ),
              ),
            ),
          ),
        );

        final target = find.byKey(choiceKey);
        expect(target, findsOneWidget);
        var data = tester.getSemantics(target).getSemanticsData();
        expect(data.label, 'Hotside Protection');
        expect(data.hasFlag(ui.SemanticsFlag.isButton), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.isSelected), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.hasEnabledState), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.isEnabled), isTrue);
        expect(data.hasAction(ui.SemanticsAction.tap), isTrue);

        await tester.tap(target);
        expect(tapCount, 1);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: JexAdaptiveProfileChoice(
                  key: choiceKey,
                  title: 'Hotside Protection',
                  icon: PhosphorIconsRegular.thermometer,
                  selected: false,
                  locked: true,
                  enabled: false,
                  onTap: () => tapCount++,
                ),
              ),
            ),
          ),
        );

        data = tester.getSemantics(target).getSemanticsData();
        expect(data.label, 'Hotside Protection');
        expect(data.hasFlag(ui.SemanticsFlag.isSelected), isFalse);
        expect(data.hasFlag(ui.SemanticsFlag.hasEnabledState), isTrue);
        expect(data.hasFlag(ui.SemanticsFlag.isEnabled), isFalse);
        expect(data.hasAction(ui.SemanticsAction.tap), isFalse);
        await tester.tap(target);
        expect(tapCount, 1);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Dashboard shared presentation components preserve their established visual contract',
    (tester) async {
      final theme = buildJexTheme(AppThemePreset.dark);
      const defaultChildKey = ValueKey<String>('dashboard-card-default-child');
      const customChildKey = ValueKey<String>('dashboard-card-custom-child');

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  JexDashboardSectionTitle(
                    'Voltage',
                    subtitle: 'Select a level',
                  ),
                  JexDashboardCard(
                    child: SizedBox(
                      key: defaultChildKey,
                      width: 12,
                      height: 12,
                    ),
                  ),
                  JexDashboardCard(
                    padding: EdgeInsets.all(11),
                    child: SizedBox(key: customChildKey, width: 12, height: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      Finder cardFinder(Key childKey) => find
          .ancestor(of: find.byKey(childKey), matching: find.byType(Container))
          .first;
      Container cardContainer(Key childKey) =>
          tester.widget<Container>(cardFinder(childKey));

      final defaultCardFinder = cardFinder(defaultChildKey);
      final defaultCard = cardContainer(defaultChildKey);
      expect(
        tester.getSize(defaultCardFinder).width,
        tester.getSize(find.byType(Scaffold)).width,
      );
      expect(defaultCard.margin, const EdgeInsets.symmetric(vertical: 4));
      expect(defaultCard.padding, const EdgeInsets.all(14));

      final decoration = defaultCard.decoration! as BoxDecoration;
      expect(decoration.color, theme.colorScheme.surface);
      expect(decoration.borderRadius, BorderRadius.circular(19));
      final border = decoration.border! as Border;
      expect(
        border.top.color,
        theme.colorScheme.outlineVariant.withValues(alpha: .78),
      );
      expect(decoration.boxShadow, hasLength(1));
      expect(decoration.boxShadow!.single.blurRadius, 16.0);
      expect(decoration.boxShadow!.single.offset, const Offset(0, 6));
      expect(cardContainer(customChildKey).padding, const EdgeInsets.all(11));

      expect(find.text('VOLTAGE'), findsOneWidget);
      expect(find.text('Select a level'), findsOneWidget);
      final heading = tester.widget<Text>(find.text('VOLTAGE'));
      expect(heading.style?.fontSize, 16.0);
      expect(heading.style?.fontWeight, FontWeight.w900);
      final subtitle = tester.widget<Text>(find.text('Select a level'));
      expect(subtitle.style?.fontSize, 11.0);
      expect(subtitle.style?.fontWeight, FontWeight.w600);
    },
  );

  testWidgets(
    'Dashboard tab transition animates keyed content and disables outgoing tabs',
    (tester) async {
      var tabId = 0;
      var outgoingTaps = 0;
      var incomingTaps = 0;
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                final renderedTabId = tabId;
                return Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        key: const ValueKey<String>('advance-dashboard-tab'),
                        onPressed: () => setState(() => tabId = 1),
                        child: const Text('Advance'),
                      ),
                      Expanded(
                        child: JexDashboardTabTransition(
                          tabId: tabId,
                          child: SizedBox.expand(
                            child: Align(
                              alignment: renderedTabId == 0
                                  ? Alignment.topLeft
                                  : Alignment.bottomRight,
                              child: Semantics(
                                container: true,
                                label: 'Tab $renderedTabId',
                                button: true,
                                onTap: renderedTabId == 0
                                    ? () => outgoingTaps++
                                    : () => incomingTaps++,
                                child: ExcludeSemantics(
                                  child: GestureDetector(
                                    key: ValueKey<String>(
                                      'dashboard-tab-$renderedTabId',
                                    ),
                                    onTap: renderedTabId == 0
                                        ? () => outgoingTaps++
                                        : () => incomingTaps++,
                                    child: Text('Tab $renderedTabId'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('advance-dashboard-tab')),
        );
        await tester.pump();

        expect(find.text('Tab 0'), findsOneWidget);
        expect(find.text('Tab 1'), findsOneWidget);
        expect(find.bySemanticsLabel('Tab 0'), findsNothing);
        expect(find.bySemanticsLabel('Tab 1'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(JexDashboardTabTransition),
            matching: find.byType(FadeTransition),
          ),
          findsNWidgets(2),
        );
        expect(
          find.descendant(
            of: find.byType(JexDashboardTabTransition),
            matching: find.byType(SlideTransition),
          ),
          findsNWidgets(2),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('dashboard-tab-0')),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(outgoingTaps, 0);

        await tester.tap(find.byKey(const ValueKey<String>('dashboard-tab-1')));
        await tester.pump();
        expect(incomingTaps, 1);

        await tester.pumpAndSettle();
        expect(find.text('Tab 0'), findsNothing);
        expect(find.text('Tab 1'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Dashboard tab transition uses a short fade without sliding under reduced motion',
    (tester) async {
      var tabId = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              disableAnimations: true,
            ),
            child: StatefulBuilder(
              builder: (context, setState) {
                final renderedTabId = tabId;
                return Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        key: const ValueKey<String>(
                          'advance-reduced-motion-tab',
                        ),
                        onPressed: () => setState(() => tabId = 1),
                        child: const Text('Advance'),
                      ),
                      Expanded(
                        child: JexDashboardTabTransition(
                          tabId: tabId,
                          child: Center(child: Text('Tab $renderedTabId')),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('advance-reduced-motion-tab')),
      );
      await tester.pump();

      expect(find.text('Tab 1'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(JexDashboardTabTransition),
          matching: find.byType(FadeTransition),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: find.byType(JexDashboardTabTransition),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );

      await tester.pumpAndSettle();
      expect(find.text('Tab 0'), findsNothing);
      expect(find.text('Tab 1'), findsOneWidget);
    },
  );

  test('Theme typography and input geometry use shared design tokens', () {
    final theme = buildJexTheme(AppThemePreset.dark);
    expect(
      theme.appBarTheme.titleTextStyle?.fontSize,
      JexTypographyTokens.appBarTitle,
    );
    final inputBorder = theme.inputDecorationTheme.border;
    expect(inputBorder, isA<OutlineInputBorder>());
    expect(
      (inputBorder! as OutlineInputBorder).borderRadius.topLeft.x,
      JexShapeTokens.inputBorderRadius,
    );
    final focusedBorder = theme.inputDecorationTheme.focusedBorder;
    expect(focusedBorder, isA<OutlineInputBorder>());
    expect(
      (focusedBorder! as OutlineInputBorder).borderSide.width,
      JexShapeTokens.focusedInputBorderWidth,
    );
    expect(JexShapeTokens.compactControlRadius, 11.0);

    final settingsSource = File('lib/settings_pages.dart').readAsStringSync();
    final ledSource = File('lib/led_controls.dart').readAsStringSync();
    const sharedControlRadius = 'JexShapeTokens.compactControlRadius';
    expect(settingsSource.split(sharedControlRadius).length - 1, 1);
    expect(ledSource.split(sharedControlRadius).length - 1, 2);
    expect(settingsSource, isNot(contains('BorderRadius.circular(11)')));
    expect(ledSource, isNot(contains('BorderRadius.circular(11)')));

    expect(JexStatisticsTypographyTokens.axisLabel, 10.0);
    final statisticsSource = File('lib/usage_statistics.dart')
        .readAsStringSync();
    const statisticsAxisToken = 'JexStatisticsTypographyTokens.axisLabel';
    expect(statisticsSource.split(statisticsAxisToken).length - 1, 3);
    expect(statisticsSource, isNot(contains('fontSize: 10')));

    final compact = buildJexCompactUiTheme(AppThemePreset.dark);
    expect(
      compact.appBarTheme.titleTextStyle?.fontSize,
      JexTypographyTokens.compactAppBarTitle,
    );
    expect(
      compact.appBarTheme.iconTheme?.size,
      JexTypographyTokens.compactAppBarIcon,
    );
    expect(
      compact.textTheme.titleLarge?.fontSize,
      JexTypographyTokens.compactTitleLarge,
    );
    expect(
      compact.textTheme.titleMedium?.fontSize,
      JexTypographyTokens.compactTitleMedium,
    );
    expect(
      compact.textTheme.titleSmall?.fontSize,
      JexTypographyTokens.compactTitleSmall,
    );
    expect(
      compact.textTheme.bodyLarge?.fontSize,
      JexTypographyTokens.compactBodyLarge,
    );
    expect(
      compact.textTheme.bodyMedium?.fontSize,
      JexTypographyTokens.compactBodyMedium,
    );
    expect(
      compact.textTheme.bodySmall?.fontSize,
      JexTypographyTokens.compactBodySmall,
    );
    expect(
      compact.textTheme.labelLarge?.fontSize,
      JexTypographyTokens.compactLabelLarge,
    );
    expect(
      compact.textTheme.labelMedium?.fontSize,
      JexTypographyTokens.compactLabelMedium,
    );
    expect(
      compact.textTheme.labelSmall?.fontSize,
      JexTypographyTokens.compactLabelSmall,
    );
    expect(
      compact.listTileTheme.titleTextStyle?.fontSize,
      JexTypographyTokens.compactListTileTitle,
    );
    expect(
      compact.listTileTheme.subtitleTextStyle?.fontSize,
      JexTypographyTokens.compactListTileSubtitle,
    );
  });

  test(
    'Firmware Update Wi-Fi password visibility is toggleable and localized',
    () {
      final source = File('lib/main.dart').readAsStringSync();
      final settings = File('lib/app_settings.dart').readAsStringSync();
      final dialogStart = source.indexOf(
        'class _FirmwareUpdateDialogState extends State<FirmwareUpdateDialog>',
      );
      expect(dialogStart, isNonNegative);
      final dialog = source.substring(dialogStart);

      expect(dialog, contains('bool passwordVisible = false;'));
      expect(dialog, contains('obscureText: !passwordVisible'));
      expect(
        dialog,
        contains("passwordVisible ? 'hidePassword' : 'showPassword'"),
      );
      expect(dialog, contains('passwordVisible = !passwordVisible;'));
      expect(
        containsDartFragment(
          dialog,
          'passwordVisible ? PhosphorIconsRegular.eyeSlash : PhosphorIconsRegular.eye',
        ),
        isTrue,
      );
      expect(settings, contains("'showPassword': {"));
      expect(settings, contains("AppLanguage.english: 'Show password'"));
      expect(
        settings,
        contains("AppLanguage.indonesia: 'Tampilkan kata sandi'"),
      );
      expect(settings, contains("'hidePassword': {"));
      expect(settings, contains("AppLanguage.english: 'Hide password'"));
      expect(
        settings,
        contains("AppLanguage.indonesia: 'Sembunyikan kata sandi'"),
      );
    },
  );

  test('Primary App surfaces use one consistent Phosphor icon family', () {
    for (final path in <String>[
      'lib/main.dart',
      'lib/floating_monitor.dart',
      'lib/usage_statistics.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(
        source,
        isNot(contains('Icons.')),
        reason: '$path should not mix Material glyphs into product UI.',
      );
    }
  });

  test(
    'Generic action glyphs stay static outside telemetry-driven indicators',
    () {
      final glyph = File('lib/jex_animated_glyph.dart').readAsStringSync();
      final app = File('lib/main.dart').readAsStringSync();
      final animation = File('lib/jex_animated_icon.dart').readAsStringSync();
      final home = File('lib/dashboard_home_tab.dart').readAsStringSync();

      expect(glyph, contains('class JexAnimatedGlyph extends StatelessWidget'));
      expect(glyph, contains('RepaintBoundary'));
      expect(glyph, contains('child: Icon('));
      expect(glyph, isNot(contains('AnimationController')));
      expect(glyph, isNot(contains('.repeat(')));
      expect(glyph, isNot(contains('Transform.scale')));
      expect(app, contains("import 'jex_animated_glyph.dart';"));
      expect(app, contains("import 'jex_animated_icon.dart';"));
      expect(animation, isNot(contains('FlutterBluePlus')));
      expect(animation, isNot(contains('BluetoothDevice')));
      expect(animation, isNot(contains('BluetoothCharacteristic')));
      expect(animation, isNot(contains('MethodChannel')));
      expect(animation, isNot(contains('FlutterSecureStorage')));
      expect(app, contains('JexAnimatedGlyph('));
      expect(app, isNot(contains('JexAnimatedIcon.glyph(')));
      expect(glyph, contains('class JexAnimatedGlyph extends StatelessWidget'));
      expect(home, contains('JexAnimatedGlyph('));
      expect(home, contains('PhosphorIconsRegular.gear'));
      expect(home, isNot(contains('JexHandcraftedGlyphKind.settings')));
      expect(app, isNot(contains('IconData? glyph;')));
      expect(app, isNot(contains('widget.glyph')));
      expect(app, isNot(contains('class _JexAnimatedIconState')));
      expect(animation, contains('class _JexAnimatedIconState'));
      expect(animation, contains('jexIconAnimationPermitted'));
    },
  );

  testWidgets('Static action glyph preserves its rendered Icon contract', (
    tester,
  ) async {
    const glyphColor = Color(0xFF5C9DFF);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: JexAnimatedGlyph(
              icon: PhosphorIconsBold.check,
              color: glyphColor,
              size: 16,
            ),
          ),
        ),
      ),
    );

    final renderedIcon = tester.widget<Icon>(
      find.byIcon(PhosphorIconsBold.check),
    );
    expect(renderedIcon.icon, PhosphorIconsBold.check);
    expect(renderedIcon.color, glyphColor);
    expect(renderedIcon.size, 16);
    expect(find.byType(JexAnimatedGlyph), findsOneWidget);
  });

  testWidgets(
    'Android reduced motion stops icon and LED ticker loops, then resumes',
    (tester) async {
      Widget surface({required bool disableAnimations}) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 240),
              disableAnimations: disableAnimations,
            ),
            child: Theme(
              data: ThemeData.dark(),
              child: Material(
                child: SizedBox(
                  width: 360,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const JexAnimatedIcon(
                        kind: JexAnimatedIconKind.battery,
                        color: Colors.white,
                        connected: true,
                      ),
                      const JexAnimatedIcon(
                        kind: JexAnimatedIconKind.voltage,
                        color: Colors.white,
                        connected: true,
                        active: true,
                        continuousLoop: true,
                      ),
                      const JexAnimatedIcon(
                        kind: JexAnimatedIconKind.fan,
                        color: Colors.white,
                        connected: true,
                        active: true,
                        level: .7,
                      ),
                      JexLedStripPreview(
                        mode: 0,
                        colorHex: '#FFFFFF',
                        active: true,
                        ledPhaseMs: 120,
                        ledCycleMs: 1000,
                        ledSyncRevision: 0,
                        modeName: 'STATIC',
                        previousEnabled: true,
                        nextEnabled: true,
                        onPrevious: () {},
                        onNext: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(surface(disableAnimations: true));
      expect(
        tester.binding.transientCallbackCount,
        0,
        reason: 'Reduced motion must stop continuous indicator and LED repaint tickers.',
      );
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(surface(disableAnimations: false));
      expect(
        tester.binding.transientCallbackCount,
        greaterThan(0),
        reason: 'Restoring motion may resume phase-driven animations.',
      );

      await tester.pumpWidget(surface(disableAnimations: true));
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'Home Voltage loop is gated by connection, known value and reduced motion',
    (tester) async {
      Widget surface({
        required bool connected,
        required bool known,
        bool disableAnimations = false,
      }) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              size: const Size(100, 100),
              disableAnimations: disableAnimations,
            ),
            child: JexAnimatedIcon(
              kind: JexAnimatedIconKind.voltage,
              color: const Color(0xFF4D8CFF),
              size: 40,
              connected: connected,
              active: known,
              continuousLoop: true,
            ),
          ),
        );
      }

      await tester.pumpWidget(surface(connected: true, known: true));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      await tester.pumpWidget(surface(connected: false, known: false));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(surface(connected: true, known: false));
      // Reconnecting with unknown Voltage may finish its one-shot warning-state
      // settle animation; the phase ticker must remain stopped afterwards.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(
        surface(connected: true, known: true, disableAnimations: true),
      );
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(surface(connected: true, known: true));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
    },
  );

  testWidgets(
    'LED preview keeps static controls outside its animated rebuild',
    (tester) async {
      Widget surface({required String modeName}) {
        return MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: JexLedStripPreview(
                  mode: 0,
                  colorHex: '#FFFFFF',
                  active: true,
                  ledPhaseMs: 110,
                  ledCycleMs: 1000,
                  ledSyncRevision: 0,
                  modeName: modeName,
                  previousEnabled: true,
                  nextEnabled: true,
                  onPrevious: () {},
                  onNext: () {},
                ),
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(surface(modeName: 'RAINBOW'));

      final preview = find.byType(JexLedStripPreview);
      final animatedBuilder = find.descendant(
        of: preview,
        matching: find.byType(AnimatedBuilder),
      );
      expect(animatedBuilder, findsOneWidget);

      final animated = tester.widget<AnimatedBuilder>(animatedBuilder);
      final staticLabel = animated.child;
      final controlsRowFinder = find.ancestor(
        of: animatedBuilder,
        matching: find.byType(Row),
      );
      expect(controlsRowFinder, findsOneWidget);
      final controlsRow = tester.widget<Row>(controlsRowFinder);
      final leftControl = controlsRow.children.first;
      final rightControl = controlsRow.children.last;

      expect(staticLabel, isA<Center>());
      expect(find.text('RAINBOW'), findsOneWidget);
      expect(find.byIcon(PhosphorIconsBold.caretLeft), findsOneWidget);
      expect(find.byIcon(PhosphorIconsBold.caretRight), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 120));

      expect(
        identical(
          staticLabel,
          tester.widget<AnimatedBuilder>(animatedBuilder).child,
        ),
        isTrue,
        reason:
            'The mode label must remain stable across LED animation frames.',
      );
      final updatedControlsRow = tester.widget<Row>(controlsRowFinder);
      expect(identical(leftControl, updatedControlsRow.children.first), isTrue);
      expect(identical(rightControl, updatedControlsRow.children.last), isTrue);

      await tester.pumpWidget(surface(modeName: 'STATIC'));
      expect(find.text('STATIC'), findsOneWidget);
    },
  );

  testWidgets(
    'iOS Reduce Motion accessibility changes stop and resume icon motion',
    (tester) async {
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      const icon = JexAnimatedIcon(
        kind: JexAnimatedIconKind.voltage,
        color: Colors.white,
        connected: true,
        active: true,
      );
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(size: Size(360, 100)),
            child: icon,
          ),
        ),
      );
      expect(
        tester.binding.transientCallbackCount,
        0,
        reason:
            'iOS Reduce Motion is separate from MediaQuery.disableAnimations.',
      );

      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      tester.binding.handleAccessibilityFeaturesChanged();
      await tester.pump();
      expect(
        tester.binding.transientCallbackCount,
        greaterThan(0),
        reason: 'The observer should resume motion after the platform preference clears.',
      );
    },
  );

  test(
    'Home NOTIFY preserves readable text inside its fixed 44dp geometry',
    () {
      final source = File('lib/home_notify.dart').readAsStringSync();
      final start = source.indexOf(
        'class HomeNotifyCard extends StatelessWidget',
      );
      expect(start, isNonNegative);
      final notify = source.substring(start);
      expect(notify, contains('height: 44'));
      expect(notify, contains('fontSize: 9.5'));
      expect(notify, contains('final fontSize = wraps ? 9.5 : 10.5;'));
      expect(notify, contains('maxLines: 2'));
      expect(notify, contains('overflow: TextOverflow.ellipsis'));
      expect(notify, isNot(contains('while (fontSize >')));
    },
  );

  testWidgets(
    'HomeNotifyCard renders disconnected and warning states in the fixed 44 dp frame',
    (tester) async {
      Widget host(HomeNotifyCard card) => MaterialApp(
        home: Scaffold(
          body: Center(child: SizedBox(width: 360, child: card)),
        ),
      );

      await tester.pumpWidget(
        host(
          const HomeNotifyCard(
            darkTheme: false,
            hasError: false,
            warning: false,
            connected: false,
            foregroundColor: Color(0xFF475467),
            label: 'Notification',
            message: 'Bluetooth disconnected.',
          ),
        ),
      );
      final disconnectedIcon = tester.widget<Icon>(
        find.byIcon(PhosphorIconsRegular.info),
      );
      expect(disconnectedIcon.color, const Color(0xFF475467));
      expect(find.byIcon(PhosphorIconsRegular.shieldCheck), findsNothing);
      expect(tester.getSize(find.byType(HomeNotifyCard)).height, 44);
      expect(find.text('Notification'), findsOneWidget);
      expect(find.text('Bluetooth disconnected.'), findsOneWidget);

      await tester.pumpWidget(
        host(
          const HomeNotifyCard(
            darkTheme: true,
            hasError: false,
            warning: true,
            connected: true,
            foregroundColor: Color(0xFFFFB72B),
            label: 'Notification',
            message: 'Hotside temperature limit reached.',
          ),
        ),
      );
      expect(tester.getSize(find.byType(HomeNotifyCard)).height, 44);
      expect(find.text('Hotside temperature limit reached.'), findsOneWidget);
    },
  );

  test('Display-menu lock policy preserves disconnected and Adaptive priority and limits Lock Voltage scope', () {
    for (var tab = 0; tab < 5; tab++) {
      expect(
        displayMenuLockReason(
          connected: false,
          adaptiveActive: false,
          adaptiveTransitioning: false,
          tabIndex: tab,
          voltageLockKnown: true,
          voltageLockActive: true,
        ),
        DisplayMenuLockReason.bluetoothDisconnected,
        reason:
            'Bluetooth disconnection must remain the highest-priority lock.',
      );
    }

    for (var tab = 0; tab < 5; tab++) {
      final expected = const <int>{0, 1, 4}.contains(tab)
          ? DisplayMenuLockReason.adaptiveActive
          : DisplayMenuLockReason.none;
      expect(
        displayMenuLockReason(
          connected: true,
          adaptiveActive: true,
          adaptiveTransitioning: false,
          tabIndex: tab,
        ),
        expected,
        reason: 'Adaptive should keep its existing Voltage/Control/Temperature gate.',
      );
    }

    for (var tab = 0; tab < 5; tab++) {
      final expected = const <int>{0, 2}.contains(tab)
          ? DisplayMenuLockReason.voltageLocked
          : DisplayMenuLockReason.none;
      expect(
        displayMenuLockReason(
          connected: true,
          adaptiveActive: false,
          adaptiveTransitioning: false,
          tabIndex: tab,
          voltageLockKnown: true,
          voltageLockActive: true,
        ),
        expected,
        reason: 'Lock Voltage alone must cover Voltage and Adaptive only.',
      );
    }

    expect(
      displayMenuLockReason(
        connected: true,
        adaptiveActive: false,
        adaptiveTransitioning: true,
        tabIndex: 1,
      ),
      DisplayMenuLockReason.adaptiveActive,
    );
    expect(
      displayMenuLockReason(
        connected: true,
        adaptiveActive: true,
        adaptiveTransitioning: false,
        tabIndex: 0,
        voltageLockKnown: true,
        voltageLockActive: true,
      ),
      DisplayMenuLockReason.adaptiveActive,
      reason: 'The pre-existing Adaptive restriction must retain priority over Lock Voltage.',
    );
    expect(
      displayMenuLockReason(
        connected: true,
        adaptiveActive: false,
        adaptiveTransitioning: false,
        tabIndex: 2,
      ),
      DisplayMenuLockReason.none,
    );
    expect(
      displayMenuLockReason(
        connected: true,
        adaptiveActive: false,
        adaptiveTransitioning: false,
        tabIndex: 2,
        voltageLockKnown: false,
        voltageLockActive: true,
      ),
      DisplayMenuLockReason.none,
      reason: 'An unknown/un-synchronized lock state must not lock the UI.',
    );
  });

  test('Dashboard derives lock policy before delegating to the keyed tab presentation', () {
    final source = File('lib/main.dart').readAsStringSync();
    final tabsStart = source.indexOf('Widget _buildTabContent()');
    final tabsEnd = source.indexOf(
      'Widget _tab(String title, int index)',
      tabsStart,
    );
    expect(tabsStart, isNonNegative);
    expect(tabsEnd, greaterThan(tabsStart));
    final composition = source.substring(tabsStart, tabsEnd);
    expect(composition, contains('displayMenuLockReason('));
    expect(composition, contains('JexDashboardLockedMenu('));
    expect(composition, contains('reason: lockReason'));
    expect(composition, isNot(contains('onConnect:')));
    expect(composition, isNot(contains('_showBluetoothMenu')));
    expect(composition, contains('return JexDashboardTabTransition('));

    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    expect(
      homeSource,
      contains('onPressed: connected ? _disconnect : _showBluetoothMenu'),
      reason: 'Home top-left Bluetooth remains the sole manual connection entry point.',
    );

    final manualFlowStart = source.indexOf('void _showBluetoothMenu() {');
    final manualFlowEnd = source.indexOf(
      'Future<void> _prepareManualConnectionSheet()',
      manualFlowStart,
    );
    expect(manualFlowStart, isNonNegative);
    expect(manualFlowEnd, greaterThan(manualFlowStart));
    final manualFlow = source.substring(manualFlowStart, manualFlowEnd);
    expect(
      manualFlow,
      contains('_connectionScanCoordinator.openManualSheet()'),
    );
    expect(manualFlow, contains('showModalBottomSheet<void>('));
    expect(manualFlow, contains('ConnectionSheetContent('));
    expect(manualFlow, contains('onScan: _startScanFromSheet'));
    expect(manualFlow, contains('onConnect: _connect'));
    expect(manualFlow, contains('connected: connected'));
    expect(manualFlow, contains('onDisconnect: _disconnect'));
    expect(manualFlow, contains('.whenComplete(_finishManualConnectionSheet)'));

    final buildStart = source.indexOf(
      'Widget build(BuildContext context) {',
      source.indexOf('class _DashboardScreenState'),
    );
    final dashboardBuild = source.substring(buildStart);
    expect(
      dashboardBuild.indexOf('_tab(JexText.of'),
      lessThan(dashboardBuild.indexOf('_buildTabContent()')),
    );
  });

  test('Peltier Adaptive and LED switches mirror manual Voltage without labels or checkmarks', () {
    final source = File('lib/main.dart').readAsStringSync();
    final controlSource = File('lib/dashboard_control_tabs.dart')
        .readAsStringSync();
    final componentSource = File('lib/dashboard_control_components.dart')
        .readAsStringSync();
    final tokenSource = File('lib/jex_design_tokens.dart').readAsStringSync();
    expect(source, contains("part 'dashboard_control_tabs.dart';"));
    expect(source, contains("part 'dashboard_control_components.dart';"));
    expect(componentSource, contains("part of 'main.dart';"));
    final rowStart = componentSource.indexOf('Widget _switchRow(');
    final rowEnd = componentSource.indexOf(
      'class JexDashboardToggle extends StatelessWidget {',
      rowStart,
    );
    expect(rowStart, isNonNegative);
    expect(rowEnd, greaterThan(rowStart));
    final row = componentSource.substring(rowStart, rowEnd);
    expect(row, contains('bool showStateLabel = true'));
    expect(row, contains('bool showCheck = true'));
    expect(row, contains('bool neutralRow = false'));
    expect(row, contains('if (showStateLabel) ...['));
    expect(row, contains('showCheck: showCheck,'));
    expect(row, contains('semanticLabel:'));
    expect(row, contains('ExcludeSemantics('));
    expect(
      row,
      contains('vertical: JexSpacingTokens.dashboardSwitchRowVerticalInset'),
    );
    expect(tokenSource, contains('dashboardSwitchRowVerticalInset = 7.0'));

    for (final marker in [
      "title: JexText.of('peltier', lang)",
      "title: JexText.of('fan', lang)",
      "title: JexText.of('adaptiveSwitch', lang)",
      "title: JexText.of('power', lang)",
    ]) {
      final start = controlSource.indexOf(marker);
      final end = controlSource.indexOf('onChanged:', start);
      expect(start, isNonNegative, reason: 'Missing switch row: $marker');
      expect(end, greaterThan(start));
      final call = controlSource.substring(start, end);
      expect(call, contains('showStateLabel: false'));
      expect(call, contains('showCheck: false'));
      expect(call, contains('neutralRow: true'));
    }
  });

  test('Core JEX Signal glyph family restores the reference-era vector construction', () {
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    final controlSource = File('lib/dashboard_control_components.dart')
        .readAsStringSync();
    final animationSource = File('lib/jex_animated_icon.dart')
        .readAsStringSync();
    final glyphSource = File('lib/jex_animated_glyph.dart').readAsStringSync();
    final painterStart = animationSource.indexOf(
      'class _JexIconPainter extends CustomPainter {',
    );
    expect(painterStart, isNonNegative);
    final painter = animationSource.substring(painterStart);
    final geometrySource = File('lib/jex_icon_geometry.dart').readAsStringSync();
    for (final kind in <String>[
      'battery',
      'hotside',
      'voltage',
      'adaptive',
      'peltier',
      'fan',
      'speed',
      'led',
      'bluetooth',
      'generic',
    ]) {
      expect(
        geometrySource,
        contains('case JexAnimatedIconKind.$kind:'),
        reason: kind,
      );
    }
    expect(painter, contains('jexGlyphInk(kind, _state)'));
    expect(painter, contains('jexGlyphPathAtSize('));
    expect(painter, isNot(contains('MaskFilter.blur')));
    expect(painter, isNot(contains('_drawGlow(')));
    expect(painter, contains('valueKnown'));
    expect(painter, contains('warningStrength'));
    expect(painter, contains('jexVoltageEdgePulsePath('));
    expect(painter, contains('fanCoasting'));
    expect(glyphSource, contains('class JexStatusIconTile'));
    expect(homeSource, contains('JexStatusIconTile('));
    expect(homeSource, contains('JexAnimatedGlyph('));
    expect(homeSource, contains('PhosphorIconsRegular.gear'));
    expect(homeSource, isNot(contains('JexHandcraftedGlyphKind.settings')));
    expect(controlSource, contains('JexStatusIconTile('));
    expect(animationSource, contains('jexIconAnimationPermitted('));
  });

  test(
    'Default Home keeps a dark header with a light lower content surface',
    () {
      expect(jexHomeHeaderUsesDarkPalette(AppThemePreset.defaultTheme), isTrue);
      expect(
        jexDashboardContentUsesDarkPalette(AppThemePreset.defaultTheme),
        isFalse,
      );
      expect(jexHomeHeaderUsesDarkPalette(AppThemePreset.light), isFalse);
      expect(jexDashboardContentUsesDarkPalette(AppThemePreset.light), isFalse);
      expect(jexHomeHeaderUsesDarkPalette(AppThemePreset.dark), isTrue);
      expect(jexDashboardContentUsesDarkPalette(AppThemePreset.dark), isTrue);

      final source = File('lib/main.dart').readAsStringSync();
      final notifyStart = source.indexOf('Widget _homeNotify()');
      expect(notifyStart, isNonNegative);
      final notifyEnd = source.indexOf('void _handle', notifyStart);
      final notify = source.substring(
        notifyStart,
        notifyEnd > notifyStart ? notifyEnd : source.length,
      );
      expect(
        notify,
        contains('jexHomeHeaderUsesDarkPalette(appThemeNotifier.value)'),
      );
      expect(
        source,
        contains('jexDashboardContentUsesDarkPalette(appThemeNotifier.value)'),
      );
    },
  );

  test('Peltier safety card uses JE styling, bilingual paired-action copy and fan-first confirmation', () {
    final source = File('lib/main.dart').readAsStringSync();
    final start = source.indexOf('Future<void> _togglePeltier(bool enabled)');
    final end = source.indexOf('if (approved != true) return;', start);
    expect(start, isNonNegative);
    expect(end, greaterThan(start));

    final dialog = source.substring(start, end);
    expect(dialog, contains('showGeneralDialog<bool>('));
    expect(dialog, contains('borderRadius: BorderRadius.circular(20)'));
    expect(dialog, contains('BoxConstraints(maxWidth: 296)'));
    expect(dialog, contains('alignment: Alignment.bottomCenter'));
    expect(dialog, isNot(contains('Center(')));
    expect(dialog, contains('DefaultTextStyle.merge('));
    expect(dialog, contains('TextDecoration.none'));
    expect(dialog, contains("fontFamily: fontFamily"));
    expect(dialog, isNot(contains('SingleChildScrollView(')));
    expect(dialog, isNot(contains('SlideTransition(')));
    expect(dialog, contains('0xFFD69A38'));
    expect(dialog, contains('peltierFanRequiredTitle'));
    expect(dialog, contains('peltierCoolingPrerequisite'));
    expect(dialog, contains('turnOnFanAndPeltier'));
    expect(dialog, contains('FilledButton.icon('));
    expect(dialog, contains('minimumSize: const Size.fromHeight(48)'));
    expect(dialog, contains('TextButton('));
    expect(dialog, contains('Navigator.pop(dialogContext, false)'));
    expect(dialog, contains('barrierDismissible: true'));
    expect(dialog, isNot(contains('AlertDialog(')));
    expect(
      JexText.of('peltierFanRequiredTitle', AppLanguage.english),
      'Fan must be ON before cooling.',
    );
    expect(
      JexText.of('peltierFanRequiredTitle', AppLanguage.indonesia),
      'Kipas harus menyala sebelum pendinginan.',
    );
    expect(
      JexText.of('turnOnFanAndPeltier', AppLanguage.english),
      'Turn on Fan & Peltier',
    );
    expect(
      JexText.of('turnOnFanAndPeltier', AppLanguage.indonesia),
      'Nyalakan Kipas & Peltier',
    );

    final fanCommand = source.indexOf(
      "final fanOk = await _sendAndWaitAck('FAN:ON')",
      end,
    );
    final fanGate = source.indexOf('if (!fanOk || !mounted)', fanCommand);
    final peltierCommand = source.indexOf("'PELTIER:ON'", fanGate);
    expect(fanCommand, greaterThan(end));
    expect(fanGate, greaterThan(fanCommand));
    expect(peltierCommand, greaterThan(fanGate));
  });

  test('LED color picker keeps 60 unique, accurately named bilingual colors accessible', () {
    expect(jexLedColorPickerMaxHeight(800), 308.0);
    expect(jexLedColorPickerMaxHeight(300), 246.0);
    expect(jexLedColorPickerMaxHeight(0), 0.0);
    expect(ledColorPresets.length, 60);
    expect(ledColorPresets.last.hex, '#FFFFFF');
    final hexes = ledColorPresets.map((preset) => preset.hex).toSet();
    final nameKeys = ledColorPresets.map((preset) => preset.nameKey).toSet();
    expect(hexes.length, 60);
    expect(nameKeys.length, 60);
    final englishNames = ledColorPresets
        .map((preset) => JexText.of(preset.nameKey, AppLanguage.english))
        .toList();
    final indonesianNames = ledColorPresets
        .map((preset) => JexText.of(preset.nameKey, AppLanguage.indonesia))
        .toList();
    expect(englishNames.toSet().length, 60);
    expect(indonesianNames.toSet().length, 60);
    expect(englishNames.every((name) => name.trim().isNotEmpty), isTrue);
    expect(indonesianNames.every((name) => name.trim().isNotEmpty), isTrue);
    expect(ledColorDisplayName('#FF4500', AppLanguage.english), 'Orange Red');
    expect(ledColorDisplayName('#FF6347', AppLanguage.english), 'Tomato');
    expect(ledColorDisplayName('#FFD700', AppLanguage.english), 'Gold');
    expect(ledColorDisplayName('#7FFF00', AppLanguage.english), 'Chartreuse');
    expect(ledColorDisplayName('#FF1493', AppLanguage.english), 'Deep Pink');
    expect(ledColorDisplayName('#40E0D0', AppLanguage.indonesia), 'Biru Pirus');

    final source = File('lib/main.dart').readAsStringSync();
    final routeStart = source.indexOf('Future<void> _showLedColorPicker()');
    final routeEnd = source.indexOf(
      '// AI-METHOD: _openFirmwareSettings',
      routeStart,
    );
    expect(routeStart, isNonNegative);
    expect(routeEnd, greaterThan(routeStart));
    final route = source.substring(routeStart, routeEnd);
    expect(route, contains('maxWidth: 312'));
    expect(
      RegExp(
        r'jexLedColorPickerMaxHeight\s*\(\s*constraints\.maxHeight\s*,?\s*\)',
      ).hasMatch(route),
      isTrue,
    );
    expect(route, contains('EdgeInsets.fromLTRB(24, 4, 24, 4)'));

    final ledSource = File('lib/led_controls.dart').readAsStringSync();
    final cardStart = ledSource.indexOf('class _JexColorPickerCardState');
    expect(cardStart, isNonNegative);
    final card = ledSource.substring(cardStart);
    expect(card, contains('Expanded('));
    expect(card, contains('Scrollbar('));
    expect(card, contains('thumbVisibility: true'));
    expect(card, contains('crossAxisCount: 6'));
    expect(card, contains('crossAxisSpacing: 2'));
    expect(card, contains('mainAxisExtent: 48'));
    expect(card, contains('SizedBox.expand('));
    expect(card, contains('width: 32'));
    expect(card, contains('height: 32'));
    expect(card, contains('minimumSize: const Size(72, 48)'));
    expect(card, isNot(contains('NeverScrollableScrollPhysics')));

    // 312-dp panel - 14-dp inner padding - 10-dp column gaps = six 48-dp targets.
    expect((312.0 - 14.0 - 10.0) / 6.0, 48.0);
  });

  test('JEX Signal shared frame uses Light/Dark semantic surface roles', () {
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    final controlSource = File('lib/dashboard_control_components.dart')
        .readAsStringSync();
    final iconSource = File('lib/jex_animated_icon.dart').readAsStringSync();
    final glyphSource = File('lib/jex_animated_glyph.dart').readAsStringSync();
    expect(glyphSource, contains('class JexStatusIconTile'));
    expect(glyphSource, contains('final bool lightTheme;'));
    expect(glyphSource, contains('final Color accent;'));
    expect(
      glyphSource,
      contains('static Color baseSurface(bool lightTheme)'),
    );
    expect(glyphSource, contains('Color(0xFFF3F6FA)'));
    expect(glyphSource, contains('Color(0xFF161E2A)'));
    expect(glyphSource, contains('cornerExponent = 4'));
    expect(glyphSource, contains('jexSquirclePath('));
    expect(
      glyphSource,
      contains('static const double gradientLuminanceDelta'),
    );
    expect(glyphSource, contains('static Color borderFor('));
    expect(glyphSource, contains('minimumGlyphContrast'));
    expect(homeSource, contains('JexStatusIconTile('));
    expect(homeSource, contains('lightTheme: !homeDark'));
    expect(homeSource, contains('lightSurfaceColor: JexStatusIconTile.surfaceFor('));
    expect(controlSource, contains('JexStatusIconTile('));
    expect(iconSource, contains('bool jexIconAnimationPermitted('));
    expect(iconSource, contains('oldDelegate.lightTheme != lightTheme'));
    expect(
      iconSource,
      contains('oldDelegate.lightSurfaceColor != lightSurfaceColor'),
    );
    expect(
      iconSource,
      contains('oldDelegate.lightOutlineColor != lightOutlineColor'),
    );
  });
  test('JEX Signal glyphs preserve clean poses when telemetry is missing', () {
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    final iconSource = File('lib/jex_animated_icon.dart').readAsStringSync();
    final stateStart = iconSource.indexOf('class _JexAnimatedIconState');
    final painterStart = iconSource.indexOf('class _JexIconPainter');
    expect(stateStart, isNonNegative);
    expect(painterStart, greaterThan(stateStart));
    final state = iconSource.substring(stateStart, painterStart);
    final painter = iconSource.substring(painterStart);
    expect(state, contains('_stopAnimationsForDisconnect()'));
    expect(state, contains('_applyReducedMotionState()'));
    expect(state, contains('WidgetsBindingObserver'));
    expect(state, contains('void dispose()'));
    expect(painter, contains('if (!valueKnown)'));
    expect(painter, contains('if (active'));
    expect(
      File('lib/jex_icon_geometry.dart').readAsStringSync(),
      contains('if (!state.valueKnown)'),
    );
    expect(painter, contains('warningStrength > .005'));
    expect(
      File('lib/jex_icon_geometry.dart').readAsStringSync(),
      contains('List<JexGlyphInk> _bluetooth('),
    );
    expect(
      homeSource,
      contains(
        "final voltageValue = connected && voltage != '--' ? voltage : '--';",
      ),
    );
    expect(homeSource, contains('connected && (animationActive ?? active)'));
    expect(homeSource, contains('continuousLoop: continuousLoop'));
    expect(painter, isNot(contains('AnimationController(')));
  });
  test(
    'JEX Signal motion is telemetry-driven and uses calm, distinct cadences',
    () {
      final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
      final controlSource = File('lib/dashboard_control_components.dart')
          .readAsStringSync();
      final iconSource = File('lib/jex_animated_icon.dart').readAsStringSync();
      expect(iconSource, contains('_retargetFanRotation('));
      expect(
        iconSource,
        contains('fanPhaseController.animateWith(simulation)'),
      );
      expect(iconSource, contains('unawaited(_coastFanToStop())'));
      expect(
        iconSource,
        contains('jexNormalizedFanProgress(fanPhaseController.value)'),
      );
      expect(iconSource, contains('jexVoltageEdgePulsePath('));
      expect(iconSource, contains('warningStrength'));
      expect(iconSource, contains('valueKnown'));
      expect(homeSource, contains('jexThermalBatteryLevel(batteryValue)'));
      expect(homeSource, contains('jexTemperatureIndicatorLevel('));
      expect(homeSource, contains('jexVoltageEnergyLevel(voltageValue)'));
      expect(homeSource, contains('continuousLoop: true'));
      expect(controlSource, contains('jexIconAnimationPermitted('));
      final controlTabsSource = File('lib/dashboard_control_tabs.dart')
          .readAsStringSync();
      expect(controlTabsSource, contains('JexAnimatedIconKind.speed'));
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.battery),
        const Duration(milliseconds: 2400),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.hotside),
        const Duration(milliseconds: 2300),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.voltage),
        const Duration(milliseconds: 1800),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.adaptive),
        const Duration(milliseconds: 3600),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.peltier),
        const Duration(milliseconds: 3200),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 5),
        const Duration(milliseconds: 2600),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 9),
        const Duration(milliseconds: 1250),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 12),
        const Duration(milliseconds: 620),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.speed),
        const Duration(milliseconds: 1800),
      );
      expect(
        jexIconAnimationDuration(JexAnimatedIconKind.led),
        const Duration(milliseconds: 2800),
      );
    },
  );
  testWidgets(
    'tamper screen explains official-build verification failure and opens developer contact',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var contactRequested = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(securityChannel, (call) async {
            if (call.method == 'openDeveloperContact') {
              contactRequested = true;
              return true;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(securityChannel, null);
      });

      final priorLanguage = appLanguageNotifier.value;
      appLanguageNotifier.value = AppLanguage.indonesia;
      addTearDown(() => appLanguageNotifier.value = priorLanguage);
      await tester.pumpWidget(const TamperApp());
      await tester.pump();

      expect(find.text('Verifikasi build resmi gagal'), findsOneWidget);
      expect(
        find.text(
          'Versi JE Cooler ini tidak dapat diverifikasi. Pasang rilis resmi lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Hubungi Pengembang'), findsOneWidget);
      expect(find.byIcon(PhosphorIconsBold.warning), findsOneWidget);

      final renderedText = tester
          .widgetList<Text>(find.byType(Text))
          .map((widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '')
          .join(' ')
          .toLowerCase();
      for (final obsolete in [
        'kontol',
        'memek',
        'anjing',
        'monyet',
        'bangsat',
        'babi',
      ]) {
        expect(renderedText, isNot(contains(obsolete)));
      }

      final screenSource = File('lib/main.dart').readAsStringSync();
      final appRootSource = File('lib/app_root.dart').readAsStringSync();
      final tamperAppStart = screenSource.indexOf(
        'class TamperApp extends StatelessWidget {',
      );
      final screenStart = screenSource.indexOf(
        'class TamperScreen extends StatelessWidget {',
      );
      final screenEnd = screenSource.indexOf(
        '\n/// Backwards-compatible alias for simple widget tests.',
        screenStart,
      );
      expect(tamperAppStart, isNonNegative);
      expect(screenStart, greaterThan(tamperAppStart));
      expect(screenEnd, greaterThan(screenStart));
      final appContract = screenSource
          .substring(tamperAppStart, screenStart)
          .toLowerCase();
      final screenContract = screenSource
          .substring(screenStart, screenEnd)
          .toLowerCase();
      expect(appContract, contains('themedata.dark(usematerial3: true)'));
      expect(appContract, contains("texttheme.apply(fontfamily: 'roboto')"));
      expect(
        containsDartFragment(
          appContract,
          'primarytexttheme: darktheme.primarytexttheme.apply(fontfamily:',
        ),
        isTrue,
      );
      expect(screenContract, contains('official build verification failed'));
      expect(screenContract, contains('verifikasi build resmi gagal'));
      expect(screenContract, contains('opendevelopercontact'));
      expect(screenContract, isNot(contains('_insult(')));

      // The App shell accepts Dashboard as an injected child and listens to the existing
      // theme/language authorities; it must not construct a second Dashboard/BLE owner.
      expect(
        appRootSource,
        contains('class JeCoolerApp extends StatelessWidget'),
      );
      expect(appRootSource, contains('required this.dashboard'));
      expect(appRootSource, contains('valueListenable: appThemeNotifier'));
      expect(appRootSource, contains('valueListenable: appLanguageNotifier'));
      expect(appRootSource, contains('child: dashboard'));
      expect(appRootSource, isNot(contains('DashboardScreen(')));

      final nativeSource = File(
        'android/app/src/main/kotlin/com/horizontalzzz/jexfyz/MainActivity.kt',
      ).readAsStringSync();
      expect(
        nativeSource,
        contains(
          '"openDeveloperContact" -> result.success(openDeveloperContact())',
        ),
      );
      expect(nativeSource, contains('Uri.parse("https://t.me/horizontalzzz")'));

      await tester.tap(find.text('Hubungi Pengembang'));
      await tester.pump();
      expect(contactRequested, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Dashboard uses one integrated vector painter for every status kind',
    () {
      final source = File('lib/jex_animated_icon.dart').readAsStringSync();
      final start = source.indexOf(
        'class _JexIconPainter extends CustomPainter {',
      );
      expect(start, isNonNegative);
      final painter = source.substring(start);
      for (final kind in <String>[
        'battery',
        'hotside',
        'voltage',
        'adaptive',
        'peltier',
        'fan',
        'speed',
        'led',
        'bluetooth',
        'generic',
      ]) {
        expect(
          File('lib/jex_icon_geometry.dart').readAsStringSync(),
          contains('case JexAnimatedIconKind.$kind:'),
          reason: kind,
        );
      }
      expect(painter, contains('Paint _stroke('));
      expect(painter, contains('Paint _fill('));
      expect(painter, contains('StrokeCap.round'));
      expect(painter, contains('StrokeJoin.round'));
      expect(painter, isNot(contains('MaskFilter.blur')));
      expect(painter, contains('jexGlyphInk(kind, _state)'));
      expect(
        File('lib/jex_icon_geometry.dart').readAsStringSync(),
        contains('const double jexGlyphStroke = 2;'),
      );
    },
  );
  test('BLE session protocol gate accepts only P1', () {
    expect(isSupportedP1Protocol('P1'), isTrue);
    expect(isSupportedP1Protocol(' p1 '), isTrue);
    expect(isSupportedP1Protocol('P2'), isFalse);
    expect(isSupportedP1Protocol(''), isFalse);
  });

  test('stale Peltier re-arm notice clears after healthy firmware state', () {
    final notice = peltierRearmNotice(45, AppLanguage.english);
    expect(
      shouldClearStaleNotifyError(
        connected: true,
        safety: 'OK',
        safetyReason: 'NONE',
        liveTelemetryReceived: true,
        notice: notice,
      ),
      isTrue,
    );
    expect(
      shouldClearStaleNotifyError(
        connected: true,
        safety: 'LOCKED',
        safetyReason: 'PELTIER_SAFETY_LATCH',
        liveTelemetryReceived: true,
        notice: notice,
      ),
      isFalse,
    );
  });

  test('ONLINE_IMAGE_VALIDATE maps to its OTA localization key', () {
    expect(
      otaStageLocalizationKey('ONLINE_IMAGE_VALIDATE'),
      'otaStageOnlineImageValidate',
    );
    expect(otaStageLocalizationKey('UNKNOWN_STAGE'), '');
  });

  testWidgets('JE Cooler dashboard renders', (tester) async {
    // AI-MEMORY / DASHBOARD-VIEWPORT-CONTRACT
    // Use a tall portrait viewport so the fixed Home canvas and production submenu render
    // without test-only overflow. This is a UI layout guard, not device-runtime validation.
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final priorLanguage = appLanguageNotifier.value;
    appLanguageNotifier.value = AppLanguage.english;
    addTearDown(() => appLanguageNotifier.value = priorLanguage);
    await tester.pumpWidget(const JeCoolerApp(dashboard: DashboardScreen()));
    await tester.pump();

    expect(find.text('JE X FYZ'), findsOneWidget);
    expect(find.text('Battery Temperature'), findsOneWidget);
    expect(find.text('Hotside Temperature'), findsOneWidget);
    expect(find.text('Voltage Indicator'), findsOneWidget);
    expect(find.text('VOLTAGE'), findsWidgets);
    expect(find.text('Low Mode'), findsOneWidget);
    expect(find.text('Mid Mode'), findsOneWidget);
    expect(find.text('High Mode'), findsOneWidget);
    expect(find.text('VERTICAL'), findsNothing);
    expect(find.text('Side Text'), findsNothing);
    expect(find.text('5V'), findsOneWidget);
    expect(find.text('9V'), findsOneWidget);
    expect(find.text('12V'), findsOneWidget);

    // The heading follows the selected app language without a category suffix.
    expect(find.text('Notification'), findsOneWidget);
    appLanguageNotifier.value = AppLanguage.indonesia;
    await tester.pump();
    expect(find.text('Notifikasi'), findsOneWidget);
    appLanguageNotifier.value = AppLanguage.english;
    await tester.pump();
    expect(find.text('Notification'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            ((widget.data ?? '').trim().startsWith('Notification •') ||
                (widget.data ?? '').trim().startsWith('Notifikasi •')),
      ),
      findsNothing,
    );
    final source = File('lib/main.dart').readAsStringSync();
    final componentSource = File('lib/dashboard_control_components.dart')
        .readAsStringSync();
    final tokenSource = File('lib/jex_design_tokens.dart').readAsStringSync();
    final notifyLabelStart = indexOfDartFragment(
      source,
      "String _notifyStateLabel() => JexText.of('notification', appLanguageNotifier.value);",
    );
    expect(notifyLabelStart, isNonNegative);
    expect(
      componentSource,
      contains('JexSpacingTokens.dashboardSwitchRowSubtitleTopGap'),
    );
    expect(tokenSource, contains('dashboardSwitchRowSubtitleTopGap = 2.0'));

    // The dashboard must render without a test-time layout exception.
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Home fixed-canvas layout remains readable across viewport, locale and theme matrix',
    (tester) async {
      final previousLanguage = appLanguageNotifier.value;
      final previousTheme = appThemeNotifier.value;
      addTearDown(() {
        appLanguageNotifier.value = previousLanguage;
        appThemeNotifier.value = previousTheme;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      for (final width in [350.0, 420.0]) {
        for (final language in AppLanguage.values) {
          for (final theme in AppThemePreset.values) {
            tester.view.physicalSize = Size(width * 3, 3200);
            tester.view.devicePixelRatio = 3.0;
            appLanguageNotifier.value = language;
            appThemeNotifier.value = theme;

            await tester.pumpWidget(
              const JeCoolerApp(dashboard: DashboardScreen()),
            );
            await tester.pump();

            expect(find.text('JE X FYZ'), findsOneWidget);
            for (final key in [
              'batteryTemperature',
              'hotsideTemperature',
              'voltageIndicator',
              'adaptiveMode',
              'peltierSwitch',
              'fanSwitch',
              'fanSpeedLabel',
              'notification',
            ]) {
              expect(
                find.text(JexText.of(key, language)),
                findsOneWidget,
                reason:
                    'Missing Home label "$key" at $width dp / $language / $theme.',
              );
            }
            for (final key in ['bluetooth', 'settings']) {
              final label = JexText.of(key, language);
              final target = find.byTooltip(label);
              expect(
                target,
                findsOneWidget,
                reason:
                    'Home action "$key" must expose its localized tooltip at $width dp / $language / $theme.',
              );
              // Assert the target inside the protected 360-dp design canvas.
              // The outer single DPI transform still requires device-level review.
              expect(
                tester.getSize(target),
                const Size(48, 48),
                reason:
                    'Home action "$key" must retain its 48-dp canvas target.',
              );
            }
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'Home must render without layout exceptions at $width dp / $language / $theme.',
            );
          }
        }
      }
    },
  );

  testWidgets(
    'Home metric color transitions use shared timing and respect reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 3.0;
      final previousLanguage = appLanguageNotifier.value;
      final previousTheme = appThemeNotifier.value;
      final dispatcher = tester.binding.platformDispatcher;
      addTearDown(() {
        appLanguageNotifier.value = previousLanguage;
        appThemeNotifier.value = previousTheme;
        dispatcher.clearAccessibilityFeaturesTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      tester.binding.handleAccessibilityFeaturesChanged();
      appLanguageNotifier.value = AppLanguage.english;
      appThemeNotifier.value = AppThemePreset.dark;

      Future<void> pumpDashboard() async {
        await tester.pumpWidget(
          const JeCoolerApp(dashboard: DashboardScreen()),
        );
        await tester.pump();
      }

      List<Duration> metricColorDurations() => tester
          .widgetList<TweenAnimationBuilder<Color?>>(
            find.byType(TweenAnimationBuilder<Color?>),
          )
          .map((animation) => animation.duration)
          .toList();

      await pumpDashboard();
      expect(metricColorDurations(), hasLength(7));
      expect(
        metricColorDurations(),
        everyElement(JexMotionTokens.dashboardStateTransition),
      );

      // Android's disableAnimations flag feeds MediaQuery.disableAnimations.
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      tester.binding.handleAccessibilityFeaturesChanged();
      await pumpDashboard();
      expect(
        metricColorDurations(),
        everyElement(JexMotionTokens.dashboardReducedMotionTransition),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dashboard tabs expose localized selected-button semantics at narrow widths',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final previousLanguage = appLanguageNotifier.value;
      final previousTheme = appThemeNotifier.value;
      addTearDown(() {
        appLanguageNotifier.value = previousLanguage;
        appThemeNotifier.value = previousTheme;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const tabKeys = ['voltage', 'control', 'adaptive', 'led', 'temperature'];
      final scenarios = [
        (AppLanguage.english, 350.0, AppThemePreset.light),
        (AppLanguage.indonesia, 420.0, AppThemePreset.dark),
      ];

      try {
        for (final (language, width, theme) in scenarios) {
          tester.view.physicalSize = Size(width * 3, 3200);
          tester.view.devicePixelRatio = 3.0;
          appLanguageNotifier.value = language;
          appThemeNotifier.value = theme;

          await tester.pumpWidget(
            const JeCoolerApp(dashboard: DashboardScreen()),
          );
          await tester.pump();

          for (
            var selectedIndex = 0;
            selectedIndex < tabKeys.length;
            selectedIndex++
          ) {
            final selectedTab = find.byKey(
              ValueKey<String>('dashboard-tab-semantics-$selectedIndex'),
            );
            await tester.tap(selectedTab);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 250));

            for (var index = 0; index < tabKeys.length; index++) {
              final tab = find.byKey(
                ValueKey<String>('dashboard-tab-semantics-$index'),
              );
              expect(tab, findsOneWidget);
              final data = tester.getSemantics(tab).getSemanticsData();
              expect(data.label, JexText.of(tabKeys[index], language));
              expect(data.hasFlag(ui.SemanticsFlag.isButton), isTrue);
              expect(
                data.hasFlag(ui.SemanticsFlag.isSelected),
                index == selectedIndex,
              );
              expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
            }
          }
        }
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  test(
    'Localization keeps language names stable and maps power states correctly',
    () {
      // AI-MEMORY / LOCALIZATION-CONTRACT
      // Language names must be English / Indonesia regardless of the selected language.
      expect(JexText.of('english', AppLanguage.english), 'English');
      expect(JexText.of('english', AppLanguage.indonesia), 'English');
      expect(JexText.of('indonesia', AppLanguage.english), 'Indonesia');
      expect(JexText.of('indonesia', AppLanguage.indonesia), 'Indonesia');
      // Indonesia uses baku UI terminology while coding identifiers remain English.
      expect(JexText.of('temperature', AppLanguage.indonesia), 'Suhu');
      expect(JexText.of('notification', AppLanguage.english), 'Notification');
      expect(JexText.of('notification', AppLanguage.indonesia), 'Notifikasi');
      expect(JexText.of('notifications', AppLanguage.english), 'Notifications');
      expect(JexText.of('notifications', AppLanguage.indonesia), 'Notifikasi');
      expect(
        JexText.of('contactDeveloper', AppLanguage.english),
        'Contact Developer',
      );
      expect(
        JexText.of('contactDeveloper', AppLanguage.indonesia),
        'Hubungi Pengembang',
      );
      expect(
        JexText.of('autoConnect', AppLanguage.indonesia),
        'Koneksi Otomatis',
      );
      expect(
        JexText.of('batteryTemperature', AppLanguage.indonesia),
        'Suhu Baterai',
      );
      expect(
        JexText.of('hotsideTemperature', AppLanguage.indonesia),
        'Suhu Sisi Panas',
      );
      expect(
        JexText.of('hotsideTemperature', AppLanguage.english),
        'Hotside Temperature',
      );
      expect(JexText.of('speed', AppLanguage.english), 'Fan');
      expect(JexText.of('speed', AppLanguage.indonesia), 'Kipas');
      expect(
        JexText.of('floatingMonitor', AppLanguage.english),
        'Floating Monitor',
      );
      expect(
        JexText.of('floatingMonitor', AppLanguage.indonesia),
        'Monitor Melayang',
      );
      expect(
        JexText.of('adaptiveOn', AppLanguage.english),
        'Adaptive Mode active.',
      );
      expect(
        JexText.of('adaptiveOff', AppLanguage.english),
        'Adaptive Mode inactive.',
      );
      expect(JexText.of('fanSpeedLabel', AppLanguage.english), 'Fan Speed');
      expect(
        JexText.of('fanSpeedLabel', AppLanguage.indonesia),
        'Kecepatan Kipas',
      );
      expect(JexText.of('power', AppLanguage.english), 'RGB Power');
      expect(JexText.of('power', AppLanguage.indonesia), 'Daya RGB');
      expect(JexText.of('voltage', AppLanguage.indonesia), 'Tegangan');
      expect(
        JexText.of('voltageIndicator', AppLanguage.indonesia),
        'Indikator Tegangan',
      );
      expect(JexText.of('brightness', AppLanguage.indonesia), 'Kecerahan');
      expect(JexText.of('default', AppLanguage.indonesia), 'Bawaan');
      expect(JexText.of('opacity', AppLanguage.indonesia), 'Transparansi');
      expect(
        JexText.of('adaptiveSwitch', AppLanguage.indonesia),
        'Sakelar Adaptif',
      );
      expect(
        JexText.of('adaptiveOn', AppLanguage.indonesia),
        'Mode Adaptif aktif.',
      );
      expect(
        JexText.of('adaptiveOff', AppLanguage.indonesia),
        'Mode Adaptif nonaktif.',
      );
      expect(JexText.of('allow', AppLanguage.indonesia), 'Izinkan');
      expect(
        JexText.of('unknownError', AppLanguage.indonesia),
        'Kesalahan tidak diketahui',
      );

      // User-facing power states are ON/OFF in English and HIDUP/MATI in Indonesia.
      expect(JexText.of('on', AppLanguage.english), 'ON');
      expect(JexText.of('off', AppLanguage.english), 'OFF');
      expect(JexText.of('on', AppLanguage.indonesia), 'HIDUP');
      expect(JexText.of('off', AppLanguage.indonesia), 'MATI');
    },
  );

  test('Every localization entry provides English and Indonesian copy', () {
    final source = File('lib/app_settings.dart').readAsStringSync();
    final entries = RegExp(r"'([^']+)'\s*:\s*\{([\s\S]*?)\},")
        .allMatches(source)
        .toList();

    expect(entries.length, greaterThanOrEqualTo(300));
    for (final entry in entries) {
      final key = entry.group(1)!;
      final translations = entry.group(2)!;
      expect(
        translations,
        contains('AppLanguage.english:'),
        reason: 'Missing English translation: $key',
      );
      expect(
        translations,
        contains('AppLanguage.indonesia:'),
        reason: 'Missing Indonesian translation: $key',
      );
    }
    expect(
      () => JexText.of('__missing_localization_key__', AppLanguage.english),
      throwsA(isA<AssertionError>()),
    );
  });

  test('Fan speed control uses the complete localized label while the Floating Monitor stays compact', () {
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    final floatingView = File('lib/floating_monitor_settings_view.dart')
        .readAsStringSync();
    final fanSpeedStart = homeSource.indexOf('Widget _homeFanSpeed()');
    expect(fanSpeedStart, isNonNegative);
    final fanSpeedSource = homeSource.substring(fanSpeedStart);
    expect(fanSpeedSource, contains("JexText.of('fanSpeedLabel', lang)"));
    expect(fanSpeedSource, contains('animatedKind: JexAnimatedIconKind.speed'));
    expect(
      floatingView,
      contains("case 'F':\n        return JexText.of('speed', lang);"),
    );
    expect(JexText.of('fanSpeedLabel', AppLanguage.english), 'Fan Speed');
    expect(
      JexText.of('fanSpeedLabel', AppLanguage.indonesia),
      'Kecepatan Kipas',
    );
  });

  test('Peltier re-arm notify uses the 1C safety hysteresis threshold', () {
    expect(
      peltierRearmNotice(45, AppLanguage.english),
      'Peltier is locked for safety. Cool Hotside to ≤ 44 °C, then try again.',
    );
    expect(
      peltierRearmNotice(45, AppLanguage.indonesia),
      'Peltier dikunci demi keselamatan. Turunkan suhu sisi panas hingga ≤ 44 °C, lalu coba lagi.',
    );
  });

  test(
    'Battery thermal colours stay ice blue through 30C and turn red at 40C',
    () {
      expect(jexThermalBatteryLevel('20.0'), 0);
      expect(jexThermalBatteryLevel('30.0°C'), 0);
      expect(jexThermalBatteryLevel('35.0'), closeTo(.5, 1e-9));
      expect(jexThermalBatteryLevel('40.0'), 1);
      expect(jexThermalBatteryLevel('45.0'), 1);
      expect(jexThermalBatteryLevel('--'), 0);
      expect(jexThermalBatteryFireActive('39.99'), isFalse);
      expect(jexThermalBatteryFireActive('40.0'), isTrue);
      expect(jexThermalBatteryFireActive('--'), isFalse);

      expect(jexThermalBatteryColor('18.0'), jexThermalIceBlue);
      expect(jexThermalBatteryColor('20.0'), jexThermalIceBlue);
      expect(jexThermalBatteryColor('30.0'), jexThermalIceBlue);
      expect(jexThermalBatteryColor('35.0'), isNot(jexThermalIceBlue));
      expect(jexThermalBatteryColor('35.0'), isNot(jexThermalRed));
      expect(jexThermalBatteryColor('40.0'), jexThermalRed);
      expect(jexThermalBatteryColor('45.0'), jexThermalRed);
      expect(jexThermalBatteryColor('--'), jexThermalIceBlue);
    },
  );

  test('Hotside colour starts ice blue at 30C and reaches red at its configured limit', () {
    expect(jexHotsideTemperatureColor('29.9', hotLimit: 45), jexThermalIceBlue);
    expect(jexHotsideTemperatureColor('30.0', hotLimit: 45), jexThermalIceBlue);
    expect(jexHotsideTemperatureColor('--', hotLimit: 45), jexThermalIceBlue);
    expect(
      jexHotsideTemperatureColor('35.0', hotLimit: 45),
      isNot(jexThermalIceBlue),
    );
    expect(
      jexHotsideTemperatureColor('40.0', hotLimit: 45),
      isNot(jexThermalRed),
    );
    expect(
      jexHotsideTemperatureColor('44.0', hotLimit: 45),
      isNot(jexThermalRed),
    );
    expect(jexHotsideTemperatureColor('45.0', hotLimit: 45), jexThermalRed);
    expect(jexHotsideTemperatureColor('35.0', hotLimit: 35), jexThermalRed);
    expect(
      jexHotsideTemperatureColor('49.0', hotLimit: 50),
      isNot(jexThermalRed),
    );
    expect(jexHotsideTemperatureColor('50.0', hotLimit: 50), jexThermalRed);
    expect(jexHotsideFireActive('44.99', hotLimit: 45), isFalse);
    expect(jexHotsideFireActive('45.0', hotLimit: 45), isTrue);
    expect(jexHotsideFireActive('--', hotLimit: 45), isFalse);
    expect(jexTemperatureIndicatorLevel('45.0', minC: 30, maxC: 45), 1);
    expect(
      jexTemperatureIndicatorLevel('44.0', minC: 30, maxC: 45),
      lessThan(1),
    );
  });

  test('Voltage colour and energy are consistent for 5V, 9V, 12V and disconnected fallback', () {
    expect(jexVoltageIndicatorColor('5V'), const Color(0xFFFFB020));
    expect(jexVoltageIndicatorColor('9V'), const Color(0xFF52E6A2));
    expect(jexVoltageIndicatorColor('12V'), const Color(0xFF4D8CFF));
    expect(jexVoltageIndicatorColor('--'), jexVoltageUnknownColor);
    expect(jexVoltageEnergyLevel('5V'), lessThan(jexVoltageEnergyLevel('9V')));
    expect(jexVoltageEnergyLevel('9V'), lessThan(jexVoltageEnergyLevel('12V')));
    expect(jexVoltageEnergyLevel('--'), 0);
  });

  test('Home sensor icon levels are clamped and never invent a missing temperature', () {
    expect(
      jexTemperatureIndicatorLevel('45 °C', minC: 20, maxC: 60),
      closeTo(.625, .0001),
    );
    expect(jexTemperatureIndicatorLevel('20°C', minC: 20, maxC: 60), 0);
    expect(jexTemperatureIndicatorLevel('80°C', minC: 20, maxC: 60), 1);
    expect(
      jexTemperatureIndicatorLevel('--', minC: 20, maxC: 60, fallback: .42),
      .42,
    );
  });

  test(
    'Home Notify connection status is localized in English and Indonesian',
    () {
      String label({
        required bool connected,
        String notice = '',
        bool connecting = false,
        bool syncing = false,
        AppLanguage language = AppLanguage.english,
      }) => homeNotifyConnectionLabel(
        notice: notice,
        isConnecting: connecting,
        isSyncing: syncing,
        connected: connected,
        language: language,
      );

      expect(label(connected: true), 'CONNECTED');
      expect(label(connected: false), 'DISCONNECTED');
      expect(
        label(connected: true, language: AppLanguage.indonesia),
        'TERHUBUNG',
      );
      expect(
        label(connected: false, language: AppLanguage.indonesia),
        'TERPUTUS',
      );
      expect(label(connected: false, connecting: true), 'CONNECTING');
      expect(label(connected: false, syncing: true), 'SYNCING');
      expect(label(connected: false, notice: 'Wireless ADB failed'), 'ERROR');
      expect(
        label(
          connected: true,
          notice: 'The device did not confirm the Peltier change.',
        ),
        'ERROR',
      );
      expect(
        label(
          connected: true,
          notice: 'Perubahan Peltier belum terkonfirmasi.',
        ),
        'ERROR',
      );
      expect(
        label(connected: false, notice: 'Bluetooth Disconnected'),
        'DISCONNECTED',
      );
      expect(
        label(connected: true, notice: 'Bluetooth Disconnected'),
        'CONNECTED',
      );
    },
  );

  test(
    'Home Fan Speed shows authoritative PWM in Adaptive and Manual at 12V',
    () {
      expect(
        homeFanSpeedDisplay(
          connected: true,
          fanOn: true,
          voltage: '12V',
          adaptiveOn: true,
          fanSpeed: 70,
          offLabel: 'OFF',
        ),
        '70%',
      );
      expect(
        homeFanSpeedDisplay(
          connected: true,
          fanOn: true,
          voltage: '12V',
          adaptiveOn: false,
          fanSpeed: 70,
          offLabel: 'OFF',
        ),
        '70%',
      );
      expect(
        homeFanSpeedDisplay(
          connected: true,
          fanOn: true,
          voltage: '9V',
          adaptiveOn: true,
          fanSpeed: 70,
          offLabel: 'OFF',
        ),
        '100%',
      );
    },
  );

  test('Floating Monitor migrates legacy FPS and Speed configuration to six metrics', () {
    final config = FloatingConfig.fromJson(
      '{"order":["F","B","H","V","A","P","S"],"selected":["F","S"]}',
    );
    expect(config.order, <String>['B', 'H', 'V', 'A', 'P', 'F']);
    expect(config.selected, <String>{'F'});
    expect(config.toMap()['metricSchemaVersion'], FloatingMetric.schemaVersion);
    final current = FloatingConfig.fromJson(config.toJson());
    expect(current.order, config.order);
    expect(current.selected, config.selected);
  });

  test('Floating Monitor state presentation keeps Adaptive and Peltier independent from Fan', () {
    const telemetry = FloatingTelemetry(
      fanOn: false,
      speed: 70,
      adaptiveOn: true,
      peltierOn: true,
      connected: true,
    );
    expect(floatingMetricVisible('F', telemetry), isTrue);
    expect(floatingMetricVisible('A', telemetry), isTrue);
    expect(floatingMetricVisible('P', telemetry), isTrue);
    expect(floatingMetricStatus('A', telemetry, AppLanguage.english), 'ACTIVE');
    expect(floatingMetricStatus('P', telemetry, AppLanguage.english), 'ON');
    expect(
      floatingMetricStatus('A', telemetry, AppLanguage.indonesia),
      'AKTIF',
    );
    expect(
      floatingMetricStatus('P', telemetry, AppLanguage.indonesia),
      'HIDUP',
    );
    expect(floatingMetricStatus('F', telemetry, AppLanguage.english), 'OFF');
    expect(floatingMetricStatus('F', telemetry, AppLanguage.indonesia), 'MATI');
  });

  test(
    'Floating Monitor separates logical Adaptive from physical Peltier states',
    () {
      const adaptiveOff = FloatingTelemetry(
        fanOn: true,
        speed: 70,
        adaptiveOn: false,
        peltierOn: false,
        connected: true,
      );
      expect(
        floatingMetricStatus('A', adaptiveOff, AppLanguage.english),
        'INACTIVE',
      );
      expect(
        floatingMetricStatus('A', adaptiveOff, AppLanguage.indonesia),
        'NONAKTIF',
      );
      expect(
        floatingMetricStatus('P', adaptiveOff, AppLanguage.english),
        'OFF',
      );
      expect(
        floatingMetricStatus('P', adaptiveOff, AppLanguage.indonesia),
        'MATI',
      );
      const disconnected = FloatingTelemetry(
        fanOn: false,
        speed: 0,
        adaptiveOn: false,
        peltierOn: false,
        connected: false,
      );
      expect(
        floatingMetricStatus('A', disconnected, AppLanguage.indonesia),
        '--',
      );
    },
  );

  test('Floating Monitor settings keeps overlay controls and removes FPS and Shizuku UI', () {
    final controller = File('lib/floating_monitor.dart').readAsStringSync();
    final floatingView = File('lib/floating_monitor_settings_view.dart')
        .readAsStringSync();
    final native = File(
      'android/app/src/main/kotlin/com/horizontalzzz/jexfyz/FloatingMonitorService.kt',
    ).readAsStringSync();

    expect(floatingView, isNot(contains('Widget _livePreview(')));
    expect(floatingView, isNot(contains('_livePreview(telemetry)')));
    expect(floatingView, contains("JexText.of('orientation', lang)"));
    expect(floatingView, contains('SegmentedButton<bool>('));
    expect(controller, isNot(contains('Shizuku')));
    expect(floatingView, isNot(contains('fpsAccessStatus')));
    expect(
      floatingView,
      contains("case 'F':\n        return JexText.of('speed', lang);"),
    );
    expect(
      native,
      contains(
        r'"F" -> "F:" + if (!data.connected) "--" else if (data.fanOn) "${data.speed}%" else offText',
      ),
    );
    expect(native, isNot(contains('SurfaceFlinger')));
  });

  test('Floating Monitor replays telemetry after service startup and resizes for live values', () {
    final floating = File('lib/floating_monitor.dart').readAsStringSync();
    final dashboard = File('lib/main.dart').readAsStringSync();
    final nativeService = File(
      'android/app/src/main/kotlin/com/horizontalzzz/jexfyz/FloatingMonitorService.kt',
    ).readAsStringSync();

    expect(
      floating,
      contains(
        'await FloatingBridge.updateData(floatingTelemetryNotifier.value)',
      ),
    );
    // Dashboard owns the authoritative telemetry snapshot and captures locale before bridge projection.
    expect(dashboard, contains('language: appLanguageNotifier.value.name'));
    expect(
      nativeService,
      contains('data.connected = obj.optBoolean("connected", false)'),
    );
    expect(nativeService, contains('hudView?.requestLayout()'));
    expect(nativeService, contains('A" -> "A:" + if (!data.connected) "--"'));
    expect(nativeService, contains('P" -> "P:" + if (!data.connected) "--"'));
    expect(nativeService, contains('F" -> "F:" + if (!data.connected) "--"'));
  });

  test('OTA result notifications accept one-shot success/failure/up-to-date events', () {
    expect(
      isTransientOtaResultEvent(
        'OTA_SUCCESS|MODE=ONLINE|STAGE=ONLINE_FLASH_SUCCESS|VERSION=V2.5|PROGRESS=100',
      ),
      isTrue,
    );
    expect(
      isTransientOtaResultEvent(
        'OTA_FAILED|MODE=LOCAL|STAGE=LOCAL_IMAGE_VERIFY|CODE=5|ERROR=UPDATE_FAILED|PROGRESS=100',
      ),
      isTrue,
    );
    expect(
      isTransientOtaResultEvent(
        'OTA_UP_TO_DATE|MODE=ONLINE|STAGE=ONLINE_UP_TO_DATE|VERSION=V2.5|PROGRESS=100',
      ),
      isTrue,
    );
    expect(isTransientOtaResultEvent('NONE'), isFalse);
    expect(
      isTransientOtaResultEvent(
        'IN_PROGRESS|MODE=ONLINE|STAGE=ONLINE_WIFI_CONNECT|PROGRESS=0',
      ),
      isFalse,
    );
  });

  test(
    'Home OTA failures use concise localized copy without raw diagnostics',
    () {
      expect(
        localizedOtaFailureSummary(
          AppLanguage.english,
          mode: 'Online',
          stage: 'Image validation',
        ),
        'Firmware update failed • Online • Image validation',
      );
      expect(
        localizedOtaFailureSummary(
          AppLanguage.indonesia,
          mode: 'Online',
          stage: 'Validasi citra',
        ),
        'Pembaruan firmware gagal • Online • Validasi citra',
      );
      expect(
        localizedOtaFailureSummary(
          AppLanguage.english,
          mode: 'OTA',
          stage: 'Unknown stage',
        ),
        'Firmware update failed',
      );
      expect(
        localizedOtaSuccessSummary(
          AppLanguage.english,
          mode: 'Online',
          version: 'V2.5',
        ),
        'Firmware update completed • Online • V2.5',
      );
      expect(
        localizedOtaSuccessSummary(
          AppLanguage.indonesia,
          mode: 'OTA',
          version: 'V2.5',
        ),
        'Pembaruan firmware selesai • V2.5',
      );

      final source = File('lib/main.dart').readAsStringSync();
      final copy = File('lib/home_notify.dart').readAsStringSync();
      expect(copy, contains('String localizedOtaResultNotice('));
      expect(copy, contains('String localizedResetReason('));
      expect(copy, contains('localizedOtaFailureSummary('));
      expect(copy, contains('localizedOtaSuccessSummary('));
      expect(copy, isNot(contains("fields['ERROR']")));
      expect(copy, isNot(contains('code \$code')));
      expect(copy, isNot(contains("raw.replaceAll('_', ' ').toLowerCase()")));
      expect(source, isNot(contains('String _friendlyOtaResult(')));
      expect(source, isNot(contains('String _friendlyReset(')));

      final compactStart = source.indexOf(
        'String _compactNotifyMessage(String message)',
      );
      final normalizerIndex = source.indexOf(
        'normalizeHomeNotifyText(',
        compactStart,
      );
      final otaFormatterIndex = source.indexOf(
        'return localizedOtaResultNotice(trimmed, appLanguageNotifier.value);',
        compactStart,
      );
      expect(compactStart, isNonNegative);
      expect(otaFormatterIndex, isNonNegative);
      expect(normalizerIndex, greaterThan(otaFormatterIndex));
    },
  );

  test('Home NOTIFY uses contrast-safe Light Mode foregrounds and preserves Dark Mode colors', () {
    final light = buildJexTheme(AppThemePreset.light);

    final successForeground = jexHomeNotifyForegroundColor(
      darkTheme: false,
      hasError: false,
      warning: false,
    );
    final warningForeground = jexHomeNotifyForegroundColor(
      darkTheme: false,
      hasError: false,
      warning: true,
    );
    final errorForeground = jexHomeNotifyForegroundColor(
      darkTheme: false,
      hasError: true,
      warning: true,
    );
    final disconnectedForeground = jexHomeNotifyForegroundColor(
      darkTheme: false,
      hasError: true,
      warning: true,
      connected: false,
    );

    expect(successForeground, const Color(0xFF027A48));
    expect(disconnectedForeground, const Color(0xFF475467));
    expect(warningForeground, const Color(0xFFB54708));
    expect(errorForeground, const Color(0xFFB42318));

    final successSurface = Color.alphaBlend(
      const Color(0xFF4DE7B7).withValues(alpha: .07),
      light.colorScheme.surface,
    );
    final warningSurface = Color.alphaBlend(
      const Color(0xFFFFB72B).withValues(alpha: .07),
      light.colorScheme.surface,
    );
    final errorSurface = Color.alphaBlend(
      const Color(0xFFFF5164).withValues(alpha: .11),
      light.colorScheme.surface,
    );

    expect(
      jexContrastRatio(successForeground, successSurface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      jexContrastRatio(warningForeground, warningSurface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      jexContrastRatio(errorForeground, errorSurface),
      greaterThanOrEqualTo(4.5),
    );

    expect(
      jexHomeNotifyForegroundColor(
        darkTheme: true,
        hasError: false,
        warning: false,
      ),
      const Color(0xFF4DE7B7),
    );
    expect(
      jexHomeNotifyForegroundColor(
        darkTheme: true,
        hasError: false,
        warning: true,
      ),
      const Color(0xFFFFB72B),
    );
    expect(
      jexHomeNotifyForegroundColor(
        darkTheme: true,
        hasError: true,
        warning: true,
      ),
      const Color(0xFFFF5164),
    );
    expect(
      jexHomeNotifyForegroundColor(
        darkTheme: true,
        hasError: true,
        warning: true,
        connected: false,
      ),
      const Color(0xFFB8C1CC),
    );

    final neutralSurface = Color.alphaBlend(
      const Color(0xFF7C8797).withValues(alpha: .08),
      light.colorScheme.surface,
    );
    expect(
      jexContrastRatio(disconnectedForeground, neutralSurface),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('Home Notify keeps a fixed-height left Row and scales wrapped copy to two lines', () {
    final source = File('lib/main.dart').readAsStringSync();
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    final notifySource = File('lib/home_notify.dart').readAsStringSync();
    final cardStart = notifySource.indexOf(
      'class HomeNotifyCard extends StatelessWidget',
    );
    expect(cardStart, isNonNegative);
    final card = notifySource.substring(cardStart);
    final adapterStart = source.indexOf('Widget _homeNotify() {');
    final adapterEnd = source.indexOf(
      'void _updateDashboardPresentation(',
      adapterStart,
    );
    expect(adapterStart, isNonNegative);
    expect(adapterEnd, greaterThan(adapterStart));
    final adapter = source.substring(adapterStart, adapterEnd);

    expect(card, contains('height: 44,'));
    expect(adapter, contains('jexHomeNotifyForegroundColor('));
    expect(
      adapter,
      contains('final hasError = connected && isNotifyErrorMessage(custom);'),
    );
    expect(card, contains('PhosphorIconsRegular.info'));
    expect(adapter, contains('connected: connected,'));
    expect(card, contains('color: foregroundColor'));
    expect(card, contains('foregroundColor.withValues(alpha: .28)'));
    expect(card, contains('color.withValues(alpha: hasError ? .11 : .08)'));
    expect(card, isNot(contains('BoxConstraints(minHeight: 44)')));
    expect(card, contains('TextPainter measure(double fontSize)'));
    expect(card, contains('final fontSize = wraps ? 9.5 : 10.5;'));
    expect(card, contains('maxLines: 2'));
    expect(card, contains('softWrap: true'));
    expect(card, contains('textAlign: TextAlign.start'));
    expect(card, contains('crossAxisAlignment: CrossAxisAlignment.start'));
    expect(card, isNot(contains('textAlign: TextAlign.center')));
    expect(card, contains('child: Row('));
    expect(card, contains('width: 45,'));
    expect(card, contains('height: 34,'));
    expect(card, contains('const SizedBox(width: 6)'));
    expect(card, isNot(contains('Stack(')));
    expect(card, isNot(contains('FittedBox(')));
    expect(card, isNot(contains('_notifyStatusLabel()')));
    expect(card, isNot(contains('noticeChipFill')));
    expect(card, isNot(contains('offlineStatusColor')));
    expect(
      source,
      isNot(contains('height: 56,\n              child: _homeNotify(),')),
    );
    final homeStart = homeSource.lastIndexOf(
      'Widget _buildHomeArea(double height)',
    );
    final notifySlot = homeSource.indexOf('_homeNotify(),', homeStart);
    expect(homeStart, isNonNegative);
    expect(notifySlot, greaterThan(homeStart));
    expect(
      homeSource
              .substring(homeStart, notifySlot)
              .split('const SizedBox(height: 2),')
              .length -
          1,
      2,
    );
    expect(
      homeSource.substring(homeStart, notifySlot),
      isNot(contains('const SizedBox(height: 3),')),
    );
    expect(
      homeSource.substring(homeStart, notifySlot),
      contains(
        "Image.asset(\n                                'assets/jexfyzcooler.png'",
      ),
    );
    final homeCooler = homeSource.substring(homeStart, notifySlot);
    expect(
      homeCooler,
      contains(
        'Expanded(\n                    // Give the cooler more horizontal room',
      ),
    );
    expect(homeCooler, contains('flex: 14,'));
    expect(homeCooler, contains('scale: 1.08,'));
    expect(homeCooler, contains('alignment: Alignment.centerRight,'));
    expect(homeCooler, contains('fit: BoxFit.contain,'));
    expect(homeCooler, isNot(contains('BoxFit.cover')));
    expect(
      homeSource.substring(homeStart, notifySlot),
      contains('height: imageHeight'),
    );
    expect(
      homeSource.substring(homeStart, notifySlot),
      isNot(contains('height: 56,')),
    );

    final categoryStart = source.indexOf('String _notifyStateLabel()');
    final categoryEnd = source.indexOf('Widget _homeNotify() {', categoryStart);
    expect(categoryStart, isNonNegative);
    expect(categoryEnd, greaterThan(categoryStart));
    expect(
      source.substring(categoryStart, categoryEnd),
      contains("JexText.of('notification', appLanguageNotifier.value)"),
    );
    expect(
      adapter,
      contains('homeHotsideLimitReached(hotsideTemp, hotLimit: hotLimit)'),
    );
  });

  test('Shared layout tokens retain the owner-approved canvas and control geometry', () {
    expect(JexLayoutTokens.masterCanvasWidth, 360.0);
    expect(JexLayoutTokens.homeCanvasHeight, 420.0);
    expect(JexLayoutTokens.homeMetricRowHeight, 45.0);
    expect(JexLayoutTokens.homeTabPillHeight, 38.0);
    expect(JexLayoutTokens.homeTabTouchHeight, 48.0);
    expect(JexLayoutTokens.minimumTouchTarget, 48.0);
    expect(JexLayoutTokens.submenuRowMinHeight, 62.0);
    expect(JexLayoutTokens.submenuToggleWidth, 54.0);
    expect(JexLayoutTokens.submenuToggleHeight, 32.0);
  });

  test(
    'Semantic design colors distinguish canvas from surface across App themes',
    () {
      for (final preset in AppThemePreset.values) {
        final theme = buildJexTheme(preset);
        final scheme = theme.colorScheme;
        final roles = JexSemanticColors.from(theme);
        expect(theme.jexCanvas, theme.scaffoldBackgroundColor);
        expect(roles.canvas, theme.scaffoldBackgroundColor);
        expect(roles.canvas, isNot(roles.surface));
        expect(roles.surface, scheme.surface);
        expect(roles.elevatedSurface, scheme.surfaceContainerHighest);
        expect(roles.raisedSurface, scheme.surfaceContainerHigh);
        expect(roles.foreground, scheme.onSurface);
        expect(roles.mutedForeground, scheme.onSurfaceVariant);
        expect(roles.outline, scheme.outlineVariant);
        expect(roles.accent, scheme.primary);
        expect(roles.accentForeground, scheme.onPrimary);
        expect(roles.error, scheme.error);
        expect(roles.onError, scheme.onError);

        expect(scheme.jexSurface, scheme.surface);
        expect(scheme.jexElevatedSurface, scheme.surfaceContainerHighest);
        expect(scheme.jexRaisedSurface, scheme.surfaceContainerHigh);
        expect(scheme.jexForeground, scheme.onSurface);
        expect(scheme.jexMutedForeground, scheme.onSurfaceVariant);
        expect(scheme.jexOutline, scheme.outlineVariant);
        expect(scheme.jexAccent, scheme.primary);
        expect(scheme.jexAccentForeground, scheme.onPrimary);
        expect(scheme.jexError, scheme.error);
        expect(scheme.jexErrorForeground, scheme.onError);
      }
    },
  );

  test('All seven Home indicator rows use uniform 45 dp vertical spacing', () {
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    final metricStart = homeSource.indexOf('Widget _homeMetric(');
    final metricEnd = homeSource.indexOf('Widget _homeStateChip(', metricStart);
    expect(metricStart, isNonNegative);
    expect(metricEnd, greaterThan(metricStart));
    final metric = homeSource.substring(metricStart, metricEnd);
    expect(JexLayoutTokens.homeMetricRowHeight, 45.0);
    expect(JexLayoutTokens.homeMetricIconColumnWidth, 45.0);
    expect(JexLayoutTokens.homeMetricIconFrameSize, 42.0);
    expect(JexLayoutTokens.homeMetricIconGlyphSize, 30.0);
    expect(metric, contains('height: JexLayoutTokens.homeMetricRowHeight'));
    expect(
      metric,
      contains('width: JexLayoutTokens.homeMetricIconColumnWidth'),
    );
    expect(metric, contains('JexStatusIconTile('));
    expect(metric, contains('size: JexLayoutTokens.homeMetricIconFrameSize'));
    expect(
      metric,
      contains('double iconSize = JexLayoutTokens.homeMetricIconGlyphSize'),
    );
  });
  test('Live cooling telemetry clears stale command errors only in a healthy state', () {
    expect(
      shouldClearStaleNotifyError(
        connected: true,
        safety: 'OK',
        safetyReason: 'NONE',
        liveTelemetryReceived: true,
        notice: 'Fan command failed.',
      ),
      isTrue,
    );
    expect(
      shouldClearStaleNotifyError(
        connected: true,
        safety: 'LOCKED',
        safetyReason: 'HOTSIDE_PROTECTION',
        liveTelemetryReceived: true,
        notice: 'Fan command failed.',
      ),
      isFalse,
    );
    expect(
      shouldClearStaleNotifyError(
        connected: true,
        safety: 'OK',
        safetyReason: 'NONE',
        liveTelemetryReceived: true,
        notice: 'Firmware update failed.',
      ),
      isFalse,
    );
    expect(
      shouldClearStaleNotifyError(
        connected: true,
        safety: 'OK',
        safetyReason: 'NONE',
        liveTelemetryReceived: false,
        notice: 'Fan command failed.',
      ),
      isFalse,
    );
  });

  test('Voltage uses the same leading slot and shared toggle geometry as control rows', () {
    expect(jexSubmenuRowMinHeight, 62.0);
    expect(jexSubmenuToggleWidth, 54.0);
    expect(jexSubmenuToggleHeight, 32.0);
  });

  test('Submenu geometry is shared between Voltage and control toggles', () {
    expect(jexSubmenuRowMinHeight, 62.0);
    expect(jexSubmenuToggleWidth, 54.0);
    expect(jexSubmenuToggleHeight, 32.0);
  });

  test('Manual voltage toggles stay theme-colored while labels keep voltage accents', () {
    final source = File('lib/main.dart').readAsStringSync();
    final controlSource = File('lib/dashboard_control_tabs.dart')
        .readAsStringSync();
    expect(source, contains("part 'dashboard_control_tabs.dart';"));
    expect(controlSource, contains("part of 'main.dart';"));
    final choiceStart = controlSource.indexOf('Widget _voltageChoiceCustom(');
    final choiceEnd = controlSource.indexOf(
      '// AI-METHOD / CONTROL-TAB CONTRACT',
      choiceStart,
    );
    expect(choiceStart, isNonNegative);
    expect(choiceEnd, greaterThan(choiceStart));
    final choice = controlSource.substring(choiceStart, choiceEnd);
    // The rail label keeps the voltage accent, darkened only as far as light-theme
    // contrast requires; the toggle itself stays theme-coloured.
    expect(choice, contains('final railAccent ='));
    expect(choice, contains('jexVoltageIndicatorColor(target)'));
    expect(choice, contains('lightThemeAccentText('));
    expect(choice, contains('color: railAccent,'));
    expect(choice, contains('accent: scheme.jexAccent,'));
    expect(choice, contains('showCheck: false,'));
    expect(choice, contains('JexDashboardToggle('));
    expect(choice, contains(r"label: '$target, $mode'"));
    expect(choice, contains('selected: active'));
    expect(choice, isNot(contains('accent: accent,')));

    final componentSource = File('lib/dashboard_control_components.dart')
        .readAsStringSync();
    final toggleStart = componentSource.indexOf(
      'class JexDashboardToggle extends StatelessWidget {',
    );
    final toggle = componentSource.substring(toggleStart);
    expect(toggle, contains('this.showCheck = true'));
    expect(toggle, contains('displayedValue && showCheck'));
  });

  test('JE X FYZ voltage helper accepts only supported voltages', () {
    expect(isVoltageCommand('5V'), isTrue);
    expect(isVoltageCommand('9v'), isTrue);
    expect(isVoltageCommand('12V'), isTrue);
    expect(isVoltageCommand('13V'), isFalse);
    expect(isVoltageCommand('BR:128'), isFalse);
  });

  test('Firmware version parsing/comparison is numeric', () {
    expect(parseFirmwareVersion('V1.7'), [1, 7]);
    expect(parseFirmwareVersion('v3'), [3, 0]);
    expect(parseFirmwareVersion('V1.7.1'), isNull);
    expect(isDifferentFirmwareVersion('V1.8', 'V1.7'), isTrue);
    expect(isDifferentFirmwareVersion('V1.7', 'V1.8'), isTrue);
    expect(isDifferentFirmwareVersion('V1.8', 'V1.8'), isFalse);
  });

  test('JE X FYZ indicator animation policy follows connection and output state', () {
    expect(
      jexIndicatorAnimationActive(connected: false, stateActive: true),
      isFalse,
    );
    expect(
      jexIndicatorAnimationActive(connected: true, stateActive: false),
      isFalse,
    );
    expect(
      jexIndicatorAnimationActive(connected: true, stateActive: true),
      isTrue,
    );

    for (final kind in [
      JexAnimatedIconKind.battery,
      JexAnimatedIconKind.hotside,
      JexAnimatedIconKind.voltage,
    ]) {
      expect(
        jexIconAnimationPermitted(
          connected: true,
          kind: kind,
          stateActive: false,
        ),
        isFalse,
        reason: '$kind must not loop without an active measured state.',
      );
      expect(
        jexIconAnimationPermitted(
          connected: true,
          kind: kind,
          stateActive: true,
        ),
        isTrue,
      );
      expect(
        jexIconAnimationPermitted(
          connected: true,
          kind: kind,
          stateActive: true,
          continuousLoop: false,
        ),
        isFalse,
        reason: '$kind uses value/warning transitions instead of an idle loop.',
      );
      expect(
        jexIconAnimationPermitted(
          connected: false,
          kind: kind,
          stateActive: true,
        ),
        isFalse,
        reason: '$kind must stop immediately when Bluetooth disconnects.',
      );
      expect(
        jexIconAnimationPermitted(
          connected: true,
          kind: kind,
          stateActive: true,
          reduceMotion: true,
        ),
        isFalse,
        reason:
            '$kind must stop its continuous loop when reduced motion is enabled.',
      );
    }

    for (final kind in [
      JexAnimatedIconKind.adaptive,
      JexAnimatedIconKind.peltier,
      JexAnimatedIconKind.fan,
      JexAnimatedIconKind.led,
    ]) {
      expect(
        jexIconAnimationPermitted(
          connected: true,
          kind: kind,
          stateActive: false,
        ),
        isFalse,
        reason: '$kind must be static while OFF.',
      );
      expect(
        jexIconAnimationPermitted(
          connected: true,
          kind: kind,
          stateActive: true,
        ),
        isTrue,
      );
      expect(
        jexIconAnimationPermitted(
          connected: false,
          kind: kind,
          stateActive: true,
        ),
        isFalse,
      );
    }
    expect(
      jexIconAnimationPermitted(
        connected: true,
        kind: JexAnimatedIconKind.speed,
        stateActive: true,
      ),
      isFalse,
      reason:
          'Fan Speed interpolates PWM updates without a decorative phase loop.',
    );
    expect(
      jexIconAnimationPermitted(
        connected: true,
        kind: JexAnimatedIconKind.bluetooth,
        stateActive: true,
      ),
      isFalse,
      reason: 'Bluetooth connection state is indicated by colour, not motion.',
    );
    expect(
      jexIconAnimationPermitted(
        connected: true,
        kind: JexAnimatedIconKind.generic,
        stateActive: true,
      ),
      isFalse,
    );

    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 5),
      const Duration(milliseconds: 2600),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 9),
      const Duration(milliseconds: 1250),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 12),
      const Duration(milliseconds: 620),
    );
    expect(
      jexIconAnimationDuration(
        JexAnimatedIconKind.fan,
        voltageLevel: 12,
        fanSpeedLevel: .5,
      ),
      const Duration(milliseconds: 1240),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.adaptive),
      const Duration(milliseconds: 3600),
    );
  });

  test(
    'Fan and Peltier indicator effects follow authoritative voltage classes',
    () {
      expect(jexVoltageAnimationLevel('5V'), 5);
      expect(jexVoltageAnimationLevel('9V'), 9);
      expect(jexVoltageAnimationLevel('12V'), 12);
      expect(jexVoltageAnimationLevel('--'), 5);

      expect(
        jexIconAnimationDuration(
          JexAnimatedIconKind.fan,
          voltageLevel: 5,
        ).inMilliseconds,
        greaterThan(
          jexIconAnimationDuration(
            JexAnimatedIconKind.fan,
            voltageLevel: 9,
          ).inMilliseconds,
        ),
      );
      expect(
        jexIconAnimationDuration(
          JexAnimatedIconKind.fan,
          voltageLevel: 9,
        ).inMilliseconds,
        greaterThan(
          jexIconAnimationDuration(
            JexAnimatedIconKind.fan,
            voltageLevel: 12,
          ).inMilliseconds,
        ),
      );

      expect(jexVoltageEnergyLevel('5V'), .25);
      expect(jexVoltageEnergyLevel('9V'), .50);
      expect(jexVoltageEnergyLevel('12V'), 1.0);

      expect(jexPeltierFrostIntensity(5), .25);
      expect(jexPeltierFrostIntensity(9), .50);
      expect(jexPeltierFrostIntensity(12), 1.0);
      expect(jexPeltierFrostParticleCount(5), 3);
      expect(jexPeltierFrostParticleCount(9), 6);
      expect(jexPeltierFrostParticleCount(12), 14);
    },
  );

  test(
    'Particle boundary fade hides both ends without flattening the middle',
    () {
      expect(jexParticleBoundaryFade(0), 0);
      expect(jexParticleBoundaryFade(.5), 1);
      expect(jexParticleBoundaryFade(1), 0);
      expect(jexParticleBoundaryFade(.09), greaterThan(0));
      expect(jexParticleBoundaryFade(.09), lessThan(1));
      expect(jexParticleBoundaryFade(.90), greaterThan(0));
      expect(jexParticleBoundaryFade(.90), lessThan(1));
      expect(jexParticleBoundaryFade(double.nan), 0);
    },
  );

  test('Fan angular velocity ramps smoothly while accumulated phase stays continuous', () {
    expect(
      jexFanRotationCyclesPerSecondAt(
        fromCyclesPerSecond: 1,
        toCyclesPerSecond: 3,
        elapsedSeconds: 0,
        transitionSeconds: 1,
      ),
      closeTo(1, 1e-9),
    );
    expect(
      jexFanRotationCyclesPerSecondAt(
        fromCyclesPerSecond: 1,
        toCyclesPerSecond: 3,
        elapsedSeconds: .5,
        transitionSeconds: 1,
      ),
      closeTo(2, 1e-9),
    );
    expect(
      jexFanRotationCyclesPerSecondAt(
        fromCyclesPerSecond: 1,
        toCyclesPerSecond: 3,
        elapsedSeconds: 1,
        transitionSeconds: 1,
      ),
      closeTo(3, 1e-9),
    );
    final atEnd = jexIntegratedFanCycles(
      fromCyclesPerSecond: 1,
      toCyclesPerSecond: 3,
      elapsedSeconds: 1,
      transitionSeconds: 1,
    );
    expect(atEnd, closeTo(2, 1e-9));
    expect(
      jexIntegratedFanCycles(
        fromCyclesPerSecond: 1,
        toCyclesPerSecond: 3,
        elapsedSeconds: 1.25,
        transitionSeconds: 1,
      ),
      closeTo(atEnd + .75, 1e-9),
    );
    expect(jexNormalizedFanProgress(math.pi * 2), closeTo(0, 1e-9));
    expect(jexNormalizedFanProgress(math.pi), closeTo(.5, 1e-9));
  });

  test('Home metric uses the shared JEX Signal frame at production size', () {
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    final homeStart = homeSource.indexOf('Widget _homeMetric(');
    final homeEnd = homeSource.indexOf('Widget _homeStateChip(', homeStart);
    expect(homeStart, isNonNegative);
    expect(homeEnd, greaterThan(homeStart));
    final metric = homeSource.substring(homeStart, homeEnd);
    expect(metric, contains('JexStatusIconTile('));
    expect(metric, contains('size: JexLayoutTokens.homeMetricIconFrameSize'));
    expect(
      metric,
      contains('double iconSize = JexLayoutTokens.homeMetricIconGlyphSize'),
    );
    expect(
      metric,
      contains('width: JexLayoutTokens.homeMetricIconColumnWidth'),
    );
    expect(metric, contains('size: iconSize'));
    expect(homeSource, contains('JexLayoutTokens.homeMetricRowHeight'));
    expect(JexLayoutTokens.homeMetricRowHeight, 45.0);
  });
  test(
    'Fan Speed level retargeting eases between values without abrupt jumps',
    () {
      expect(
        jexSmoothFanSpeedLevel(from: .2, to: .8, progress: 0),
        closeTo(.2, 1e-9),
      );
      expect(
        jexSmoothFanSpeedLevel(from: .2, to: .8, progress: .5),
        closeTo(.5, 1e-9),
      );
      expect(
        jexSmoothFanSpeedLevel(from: .2, to: .8, progress: 1),
        closeTo(.8, 1e-9),
      );
      expect(
        jexSmoothFanSpeedLevel(from: .2, to: .8, progress: .25),
        lessThan(.35),
      );
      expect(
        jexSmoothFanSpeedLevel(from: .2, to: .8, progress: .75),
        greaterThan(.65),
      );
    },
  );

  test(
    'Fan Speed needle follows retargeted PWM on the reference analog gauge',
    () {
      final source = File('lib/jex_animated_icon.dart').readAsStringSync();
      final painterStart = source.indexOf(
        'class _JexIconPainter extends CustomPainter {',
      );
      final painter = source.substring(painterStart);
      final paintStart = painter.indexOf(
        'void paint(Canvas canvas, Size size)',
      );
      final geometry = File('lib/jex_icon_geometry.dart').readAsStringSync();
      final speedStart = geometry.indexOf('List<JexGlyphInk> _speed(');
      final speedEnd = geometry.indexOf('List<JexGlyphInk> _led(', speedStart);
      expect(painterStart, isNonNegative);
      expect(paintStart, isNonNegative);
      expect(speedStart, isNonNegative);
      expect(speedEnd, greaterThan(speedStart));
      final speed = geometry.substring(speedStart, speedEnd);
      expect(
        speed,
        contains('final safeLevel = state.valueKnown ? state._level : 0.0;'),
      );
      expect(speed, contains('final needleAngle = start + sweep * safeLevel;'));
      expect(speed, contains('_line(12, 12, tip.dx, tip.dy)'));
      expect(speed, isNot(contains('jexFanSpeedNeedleWobble')));
      expect(speed, isNot(contains('progress')));
      expect(
        jexSmoothFanSpeedLevel(from: .2, to: .8, progress: .5),
        closeTo(.5, 1e-9),
      );
    },
  );
  test('Thermal warning repaint tracks warning strength changes', () {
    final animationSource = File('lib/jex_animated_icon.dart')
        .readAsStringSync();
    final painterStart = animationSource.indexOf(
      'class _JexIconPainter extends CustomPainter {',
    );
    final painterEnd = animationSource.length;
    expect(painterStart, isNonNegative);
    expect(painterEnd, greaterThan(painterStart));
    final painter = animationSource.substring(painterStart, painterEnd);
    final repaintStart = painter.indexOf(
      'bool shouldRepaint(covariant _JexIconPainter oldDelegate) =>',
    );
    expect(repaintStart, isNonNegative);
    final repaint = painter.substring(repaintStart);
    expect(repaint, contains('oldDelegate.warningStrength != warningStrength'));
    expect(repaint, isNot(contains('oldDelegate.warning != warning')));
  });

  test('LED palette exposes the current 60 RGB colors', () {
    expect(ledColorPalette, hasLength(60));
    expect(ledColorPalette.first, '#800000');
    expect(ledColorPalette.last, '#FFFFFF');
    expect(ledColorPalette, contains('#FFFFFF'));
    expect(ledColorPalette, isNot(contains('#000000')));
    for (final hex in ledColorPalette) {
      expect(RegExp(r'^#[0-9A-F]{6}$').hasMatch(hex), isTrue);
      expect(ledPaletteColor(hex), isA<Color>());
    }
  });
  test('LED modes preserve firmware IDs while Mirror Pulse is retired', () {
    expect(supportedLedModeIds, [1, 2, 4, 5, 6, 7]);
    expect(isSupportedLedModeId(1), isTrue);
    expect(isSupportedLedModeId(3), isFalse);
    expect(ledModeDisplayIndex(4), 2);
    expect(ledModeDisplayIndex(7), 5);
    expect(ledFirmwareModeForDisplayIndex(2), 4);
    expect(ledFirmwareModeForDisplayIndex(5), 7);
  });

  test('LED sync snapshot parses mode, phase and cycle atomically', () {
    final parsed = LedSyncSnapshot.parse('4,1601,1600');
    expect(parsed, isNotNull);
    expect(parsed!.mode, 4);
    expect(parsed.phaseMs, 1);
    expect(parsed.cycleMs, 1600);
    expect(LedSyncSnapshot.parse('4,20'), isNull);
    expect(LedSyncSnapshot.parse('3,0,2400')?.mode, 3);
    expect(LedSyncSnapshot.parse('8,0,1000'), isNull);
  });

  test('LED preview stays vivid independently of hardware Brightness', () {
    final red = ledPreviewColors(
      mode: 1,
      phaseMs: 0,
      baseColor: '#FF1744',
    ).first;
    expect(red.red, 255);
    expect(red.green, 23);
    expect(red.blue, 68);
    expect(ledPreviewPixelOpacity(mode: 1, level: 1, active: true), 1.0);
    expect(ledPreviewPixelOpacity(mode: 1, level: 0, active: true), 1.0);
    expect(ledPreviewPixelOpacity(mode: 7, level: .2, active: true), 1.0);
  });

  test(
    'Patterned LED preview uses a pale baseline for truly inactive pixels',
    () {
      final red = ledPaletteColor('#FF1744');
      final inactiveComet = ledPreviewPixelColor(
        mode: 4,
        level: 0,
        animatedColor: red,
        active: true,
        darkTheme: true,
      );
      final activeComet = ledPreviewPixelColor(
        mode: 4,
        level: 1,
        animatedColor: red,
        active: true,
        darkTheme: true,
      );
      final poweredOff = ledPreviewPixelColor(
        mode: 1,
        level: 1,
        animatedColor: red,
        active: false,
        darkTheme: true,
      );

      expect(inactiveComet, const Color(0xFFCDD4DF));
      expect(activeComet, red);
      expect(poweredOff, const Color(0xFFCDD4DF));
      expect(ledPreviewPixelOpacity(mode: 4, level: 0, active: true), 1.0);
    },
  );

  test(
    'Display menus anchor to the display area on normal and short screens',
    () {
      expect(
        displayMenuOverlayTop(screenWidth: 360, availableHeight: 900),
        492.0,
      );
      expect(
        displayMenuOverlayTop(screenWidth: 360, availableHeight: 400),
        256.0,
      );
    },
  );

  test(
    'Voltage painter restores the classic tall bolt and travelling edge pulses',
    () {
      final source = File('lib/jex_animated_icon.dart').readAsStringSync();
      final painterStart = source.indexOf(
        'class _JexIconPainter extends CustomPainter {',
      );
      final painter = source.substring(painterStart);
      final voltageStart = painter.indexOf('void _paintVoltage(');
      final voltageEnd = painter.indexOf('void _drawEdgePulse(');
      expect(voltageStart, isNonNegative);
      expect(voltageEnd, greaterThan(voltageStart));
      final voltage = painter.substring(voltageStart, voltageEnd);
      expect(
        voltage,
        contains('final bolt = voltageBoltGeometry?.path ?? jexVoltageBoltPath(s);'),
      );
      expect(voltage, contains('ui.Gradient.linear('));
      expect(voltage, contains('Path.combine(PathOperation.intersect, bolt, band)'));
      expect(voltage, contains('_drawEdgePulse('));
      expect(voltage, contains('voltageBoltGeometry?.metric'));
      final pulseStart = painter.indexOf('void _drawEdgePulse(');
      final pulse = painter.substring(pulseStart);
      // The travelling spark stays clipped to the bolt contour.
      expect(pulse, contains('canvas.clipPath(bolt)'));
      expect(source, contains('class JexVoltagePathMetric'));
      expect(source, contains('jexVoltageEdgePulsePath('));
    },
  );
  test('Voltage outline metrics are cached before painter execution', () {
    final source = File('lib/jex_animated_icon.dart').readAsStringSync();
    final stateStart = source.indexOf('class _JexAnimatedIconState');
    final painterStart = source.indexOf(
      'class _JexIconPainter extends CustomPainter {',
    );
    final geometryStart = source.indexOf('class _JexVoltageBoltGeometry {');
    final geometryEnd = source.indexOf(
      'class JexAnimatedIcon extends StatefulWidget {',
      geometryStart,
    );
    expect(stateStart, isNonNegative);
    expect(painterStart, greaterThan(stateStart));
    expect(geometryStart, isNonNegative);
    expect(geometryEnd, greaterThan(geometryStart));
    final geometry = source.substring(geometryStart, geometryEnd);
    expect(geometry, contains('path.computeMetrics().iterator'));
    expect(geometry, contains('usablePathMetric'));
    expect('computeMetrics()'.allMatches(geometry), hasLength(1));
    final state = source.substring(stateStart, painterStart);
    expect(state, contains('_refreshVoltageBoltGeometry();'));
    final painter = source.substring(painterStart);
    expect(painter, contains('voltageBoltGeometry?.metric'));
    expect(painter, isNot(contains('.computeMetrics(')));
  });
  test('JEX Signal motion cadences are distinct and tuned for legibility', () {
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.battery),
      const Duration(milliseconds: 2400),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.hotside),
      const Duration(milliseconds: 2300),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.voltage),
      const Duration(milliseconds: 1800),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.adaptive),
      const Duration(milliseconds: 3600),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.peltier),
      const Duration(milliseconds: 3200),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 5),
      const Duration(milliseconds: 2600),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 9),
      const Duration(milliseconds: 1250),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.fan, voltageLevel: 12),
      const Duration(milliseconds: 620),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.speed),
      const Duration(milliseconds: 1800),
    );
    expect(
      jexIconAnimationDuration(JexAnimatedIconKind.led),
      const Duration(milliseconds: 2800),
    );
  });
  test('LED color palette has 60 hue-ordered presets with localized names', () {
    expect(ledColorPalette, hasLength(60));
    expect(ledColorDisplayName('#FF1744', AppLanguage.english), 'Candy Red');
    expect(
      ledColorDisplayName('#FF1744', AppLanguage.indonesia),
      'Merah Permen',
    );
    expect(ledColorDisplayName('#A85D32', AppLanguage.indonesia), 'Kayu Manis');
    expect(ledColorDisplayName('#FFFFFF', AppLanguage.english), 'White');
    expect(ledColorDisplayName('#FF0000', AppLanguage.english), 'Red');
    expect(ledColorDisplayName('#00FFFF', AppLanguage.english), 'Cyan');
    expect(ledColorDisplayName('#FFB6C1', AppLanguage.english), 'Pink');
    expect(ledColorDisplayName('#ABCDEF', AppLanguage.english), 'Custom Color');
    expect(JexText.of('select', AppLanguage.english), 'Select');
    expect(JexText.of('select', AppLanguage.indonesia), 'Pilih');
    expect(ledColorPalette, isNot(contains('#000000')));
  });

  test('LED UI keeps its own color menu anchored to the display region', () {
    final source = File('lib/main.dart').readAsStringSync();
    final componentSource = File('lib/dashboard_control_components.dart')
        .readAsStringSync();
    final controlSource = File('lib/dashboard_control_tabs.dart')
        .readAsStringSync();
    final ledSource = File('lib/led_controls.dart').readAsStringSync();
    expect(ledSource, contains('widget.modeName.toUpperCase()'));
    expect(ledSource, isNot(contains('widget.modeNumber')));
    expect(controlSource, contains('ledColorDisplayName(rgbColor, lang)'));
    expect(
      containsDartFragment(
        componentSource,
        "JexText.of(displayedValue ? 'on' : 'off', language)",
      ),
      isTrue,
    );
    expect(
      componentSource,
      contains('final displayedValue = stateKnown && value;'),
    );
    final colorDialogStart = source.indexOf(
      'Future<void> _showLedColorPicker() async {',
    );
    final colorDialogEnd = source.indexOf(
      '// AI-METHOD: _openFirmwareSettings',
      colorDialogStart,
    );
    expect(colorDialogStart, isNonNegative);
    expect(colorDialogEnd, greaterThan(colorDialogStart));
    final colorDialog = source.substring(colorDialogStart, colorDialogEnd);
    expect(colorDialog, contains('Alignment.bottomCenter'));
    expect(colorDialog, isNot(contains('displayMenuOverlayTop(')));
    expect(colorDialog, isNot(contains('SingleChildScrollView')));
    expect(colorDialog, contains('onCancel:'));
    expect(colorDialog, contains('barrierDismissible: false'));
    expect(
      RegExp(r'PopScope<void>\s*\(\s*canPop:\s*false').hasMatch(colorDialog),
      isTrue,
    );
    expect(colorDialog, contains('onSelect: _setRgbColor'));
    final colorCardStart = ledSource.indexOf('class JexColorPickerCard');
    expect(colorCardStart, isNonNegative);
    final colorCard = ledSource.substring(colorCardStart);
    // Compact anchored picker: compact heading, readable action labels and 48-dp swatches.
    expect(colorCard, contains('fontSize: 19'));
    expect(colorCard, contains('fontSize: 14'));
    expect(colorCard, contains('height: 48'));
    expect(colorCard, contains('mainAxisExtent: 48'));
    expect(colorCard, contains('alignment: Alignment.centerLeft'));
    expect(colorCard, contains('alignment: Alignment.centerRight'));
    expect(colorCard, contains("JexText.of('select', lang)"));
    expect(
      colorCard,
      contains('onPressed: _isApplying ? null : _applySelection'),
    );
    expect(colorCard, contains('setState(() => _draftSelected = value)'));
    expect(
      colorCard,
      contains('final applied = await widget.onSelect(_draftSelected);'),
    );
    expect(
      colorCard,
      contains('if (applied && mounted) Navigator.of(context).pop()'),
    );
    expect(colorCard, isNot(contains('onTap: () => widget.onSelect(')));
    expect(ledSource, contains("JexText.of('cancel', lang)"));
    expect(source, contains('Future<bool> _setRgbColor(String hex) async'));
    expect(source, contains('colors: ledColorPresets'));
    expect(colorDialog, contains('maxWidth: 312'));
    expect(source, contains('showGeneralDialog<void>'));
  });

  test('LED preview exposes the physical 4-left/4-right pixel map', () {
    final staticLevels = ledPreviewLevels(mode: 1, phaseMs: 0);
    final retiredModeFallsBackToStatic = ledPreviewLevels(mode: 3, phaseMs: 0);
    final cometHead = ledPreviewLevels(mode: 4, phaseMs: 0);
    final dualChase = ledPreviewLevels(mode: 5, phaseMs: 0);
    final colors = ledPreviewColors(mode: 1, phaseMs: 0, baseColor: '#FFFFFF');

    expect(staticLevels, hasLength(8));
    expect(staticLevels, everyElement(1.0));
    expect(retiredModeFallsBackToStatic, everyElement(1.0));
    expect(cometHead[0], 1.0);
    expect(cometHead[7], greaterThan(0.0));
    expect(cometHead[6], greaterThan(0.0));
    expect(dualChase[0], 1.0);
    expect(dualChase[7], 1.0);

    expect(colors, hasLength(8));
    expect(colors.first.red, 255);
    expect(colors.first.green, 255);
    expect(colors.first.blue, 255);
  });

  testWidgets(
    'LED preview repaints both strip painters when render mode changes',
    (tester) async {
      Widget surface(int mode) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: JexLedStripPreview(
                mode: mode,
                colorHex: '#FF1744',
                active: true,
                ledPhaseMs: 0,
                ledCycleMs: 1000,
                ledSyncRevision: 0,
                modeName: 'STATIC',
                previousEnabled: true,
                nextEnabled: true,
                onPrevious: () {},
                onNext: () {},
              ),
            ),
          ),
        ),
      );

      List<CustomPainter> stripPainters() => tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(JexLedStripPreview),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.painter)
          .whereType<CustomPainter>()
          .toList();

      await tester.pumpWidget(surface(1));
      final oldPainters = stripPainters();
      expect(oldPainters, hasLength(2));

      // Mode 3 is retired and intentionally falls back to Static presentation.
      // The levels and RGB colors match mode 1; only mode-dependent painter
      // behavior (glow opacity/radius) differs.
      expect(
        ledPreviewLevels(mode: 1, phaseMs: 0),
        equals(ledPreviewLevels(mode: 3, phaseMs: 0)),
      );
      expect(
        ledPreviewColors(mode: 1, phaseMs: 0, baseColor: '#FF1744'),
        equals(ledPreviewColors(mode: 3, phaseMs: 0, baseColor: '#FF1744')),
      );

      await tester.pumpWidget(surface(3));
      final newPainters = stripPainters();
      expect(newPainters, hasLength(2));
      for (var index = 0; index < newPainters.length; index++) {
        expect(
          newPainters[index].shouldRepaint(oldPainters[index]),
          isTrue,
          reason:
              'Both LED strips must repaint after their render mode changes.',
        );
      }
    },
  );

  test('Voltage and Bluetooth glyphs retain the classic bolt pulse and static rune', () {
    final source = File('lib/jex_animated_icon.dart').readAsStringSync();
    final painterStart = source.indexOf(
      'class _JexIconPainter extends CustomPainter {',
    );
    final painter = source.substring(painterStart);
    final voltageStart = painter.indexOf('void _paintVoltage(');
    final voltageEnd = painter.indexOf('void _drawEdgePulse(');
    final geometrySource = File('lib/jex_icon_geometry.dart').readAsStringSync();
    final bluetoothStart = geometrySource.indexOf('List<JexGlyphInk> _bluetooth(');
    final bluetoothEnd = geometrySource.indexOf(
      'List<JexGlyphInk> _generic(',
      bluetoothStart,
    );
    expect(voltageStart, isNonNegative);
    expect(voltageEnd, greaterThan(voltageStart));
    expect(bluetoothStart, isNonNegative);
    expect(bluetoothEnd, greaterThan(bluetoothStart));
    final voltage = painter.substring(voltageStart, voltageEnd);
    final bluetooth = geometrySource.substring(bluetoothStart, bluetoothEnd);
    expect(
      voltage,
      contains('final bolt = voltageBoltGeometry?.path ?? jexVoltageBoltPath(s);'),
    );
    expect(voltage, contains('_drawEdgePulse('));
    expect(voltage, contains('if (!valueKnown)'));
    expect(bluetooth, contains('JexGlyphInk.stroke(_line('));
    expect(bluetooth, isNot(contains('_arc(')));
    expect(bluetooth, isNot(contains('progress')));
    expect(bluetooth, isNot(contains('activity')));
  });

  test('LED phase helper wraps elapsed time from the firmware sync anchor', () {
    expect(
      jexSynchronizedLedPhaseMs(
        phaseAnchorMs: 950,
        elapsedSinceAnchorMs: 100,
        cycleMs: 1000,
      ),
      50,
    );
    expect(
      jexSynchronizedLedPhaseMs(
        phaseAnchorMs: 250,
        elapsedSinceAnchorMs: 75,
        cycleMs: 1000,
      ),
      325,
    );
    expect(
      jexSynchronizedLedPhaseMs(
        phaseAnchorMs: 900,
        elapsedSinceAnchorMs: -10,
        cycleMs: 1000,
      ),
      900,
    );
    expect(
      jexSynchronizedLedPhaseMs(
        phaseAnchorMs: 900,
        elapsedSinceAnchorMs: 10,
        cycleMs: 0,
      ),
      0,
    );
  });

  test(
    'LED preview re-anchors on sync revision without resetting its clock',
    () {
      final source = File('lib/led_controls.dart').readAsStringSync();
      final stateStart = source.indexOf('class _JexLedStripPreviewState');
      final updateStart = source.indexOf(
        'void didUpdateWidget(covariant JexLedStripPreview oldWidget)',
        stateStart,
      );
      final updateEnd = source.indexOf('@override', updateStart);
      expect(stateStart, isNonNegative);
      expect(updateStart, greaterThan(stateStart));
      expect(updateEnd, greaterThan(updateStart));
      final update = source.substring(updateStart, updateEnd);
      expect(
        update,
        contains('widget.ledSyncRevision != oldWidget.ledSyncRevision'),
      );
      expect(
        update,
        contains(
          '_phaseAnchorMs = widget.ledPhaseMs % _safeCycle(widget.ledCycleMs);',
        ),
      );
      expect(
        update,
        contains('_phaseAnchorElapsedMs = _phaseClock.elapsedMilliseconds;'),
      );

      final motionStart = source.indexOf(
        'void _applyMotionPreference()',
        stateStart,
      );
      final motionEnd = source.indexOf('@override', motionStart);
      final motion = source.substring(motionStart, motionEnd);
      expect(motion, contains('controller.stop();'));
      expect(motion, isNot(contains('_phaseAnchorMs =')));
      expect(motion, isNot(contains('_phaseClock.reset()')));
    },
  );

  test('LED preview timing matches the firmware animation cycles', () {
    expect(ledAnimationCycleMs(1), 1000);
    expect(ledAnimationCycleMs(2), 2200);
    expect(ledAnimationCycleMs(3), 1000);
    expect(ledAnimationCycleMs(4), 1600);
    expect(ledAnimationCycleMs(5), 900);
    expect(ledAnimationCycleMs(6), 1800);
    expect(ledAnimationCycleMs(7), 30000);

    final yellow = ledPreviewColors(
      mode: 7,
      phaseMs: 5000,
      baseColor: '#FFFFFF',
    ).first;
    expect(yellow.red, greaterThan(240));
    expect(yellow.green, greaterThan(240));
    expect(yellow.blue, lessThan(20));
  });

  test('LED localization matches the six supported modes', () {
    expect(JexText.of('ledModeStatic', AppLanguage.english), 'Static');
    expect(JexText.of('ledModeBreath', AppLanguage.english), 'Breathing');
    expect(JexText.of('ledModeComet', AppLanguage.english), 'Comet');
    expect(JexText.of('ledModeDualChase', AppLanguage.english), 'Dual Chase');
    expect(JexText.of('leftRight', AppLanguage.english), 'Left / Right');
    expect(JexText.of('leftRight', AppLanguage.indonesia), 'Kiri / Kanan');
    expect(JexText.of('ledModeRainbow', AppLanguage.english), 'Rainbow');
    expect(
      JexText.of('ledModeUnsupported', AppLanguage.english),
      'Unsupported',
    );
    expect(
      JexText.of('ledModeUnsupported', AppLanguage.indonesia),
      'Tidak didukung',
    );
    expect(JexText.of('ledModeComet', AppLanguage.indonesia), 'Komet');
  });

  test('Fan uses one three-blade vector and keeps phase-continuous coast', () {
    final source = File('lib/jex_animated_icon.dart').readAsStringSync();
    final painterStart = source.indexOf(
      'class _JexIconPainter extends CustomPainter {',
    );
    final stateStart = source.indexOf('class _JexAnimatedIconState');
    expect(stateStart, isNonNegative);
    expect(painterStart, greaterThan(stateStart));
    final painter = source.substring(painterStart);
    final state = source.substring(stateStart, painterStart);
    final fanGeometry = File('lib/jex_icon_geometry.dart').readAsStringSync();
    expect(fanGeometry, contains('for (var blade = 0; blade < 3; blade++)'));
    expect(fanGeometry, contains('_arc(12, 12, 5.6, base - 8, 80)'));
    expect(fanGeometry, contains('state.coasting ?'));
    expect(painter, contains('fanCoasting'));
    expect(state, contains('fanPhaseController.animateWith(simulation)'));
    expect(state, contains('_retargetFanRotation('));
    expect(state, contains('unawaited(_coastFanToStop())'));
  });
  test('Fan voltage/PWM retarget integrates angular velocity without a phase reset', () {
    final animationSource = File('lib/jex_animated_icon.dart')
        .readAsStringSync();
    final stateStart = animationSource.indexOf('class _JexAnimatedIconState');
    // Include the State.build method, where normalized accumulated phase is passed into the painter.
    final stateEnd = animationSource.indexOf(
      'class _JexIconPainter extends CustomPainter {',
      stateStart,
    );
    expect(stateStart, isNonNegative);
    expect(stateEnd, greaterThan(stateStart));
    final iconState = animationSource.substring(stateStart, stateEnd);

    expect(
      animationSource,
      contains('class _JexFanRotationSimulation extends Simulation'),
    );
    expect(animationSource, contains('double jexIntegratedFanCycles('));
    expect(
      animationSource,
      contains('double jexFanRotationCyclesPerSecondAt('),
    );
    expect(iconState, contains('TickerFuture _retargetFanRotation('));
    expect(iconState, contains('startPhaseRadians: fanPhaseController.value'));
    expect(iconState, contains('fanPhaseController.animateWith(simulation)'));
    expect(iconState, contains('_launchFanRotationRetarget('));
    expect(iconState, contains('fanPhaseController.dispose();'));
    expect(iconState, contains('unawaited(_coastFanToStop());'));
    expect(iconState, contains('stopAtTarget: true'));
    expect(iconState, isNot(contains('_animateFanToCycleBoundary')));
    expect(iconState, isNot(contains('_fanCoastStartProgress')));
    expect(iconState, contains('_resetFanRotation();'));
    expect(
      iconState,
      contains('jexNormalizedFanProgress(fanPhaseController.value)'),
    );
  });

  test('Indicator animations stop on disconnect and OFF glyphs stay fully coloured', () {
    final source = File('lib/jex_animated_icon.dart').readAsStringSync();
    final stateStart = source.indexOf('class _JexAnimatedIconState');
    final painterStart = source.indexOf(
      'class _JexIconPainter extends CustomPainter {',
    );
    expect(stateStart, isNonNegative);
    expect(painterStart, greaterThan(stateStart));
    final state = source.substring(stateStart, painterStart);
    final painter = source.substring(painterStart);
    expect(state, contains('void _stopAnimationsForDisconnect()'));
    expect(state, contains('frostTransitionController.stop();'));
    expect(state, contains('speedLevelTransitionController.stop();'));
    expect(state, contains('jexIconAnimationPermitted('));
    expect(state, contains('if (!widget.connected)'));
    expect(state, contains('_fanCoasting'));
    expect(state, contains('_resumeCycleWithoutPhaseSnap();'));
    expect(
      state,
      contains('Future<void> _finishIconCycleBoundary(int durationMs) async'),
    );
    expect(state, contains('curve: Curves.linear'));
    expect(state, isNot(contains('final idleBreath')));
    final geometrySource = File('lib/jex_icon_geometry.dart').readAsStringSync();
    for (final kind in <String>[
      'battery',
      'hotside',
      'voltage',
      'adaptive',
      'peltier',
      'fan',
      'speed',
      'led',
      'bluetooth',
      'generic',
    ]) {
      expect(
        geometrySource,
        contains('case JexAnimatedIconKind.$kind:'),
        reason: kind,
      );
    }
    expect(painter, contains('oldDelegate.valueKnown != valueKnown'));
    expect(painter, contains('oldDelegate.fanCoasting != fanCoasting'));
    expect(painter, isNot(contains('MaskFilter.blur')));
    expect(painter, isNot(contains('_drawGlow(')));
    expect(painter, isNot(contains('AnimationController(')));
    final bluetoothStart = geometrySource.indexOf('List<JexGlyphInk> _bluetooth(');
    final bluetoothEnd = geometrySource.indexOf(
      'List<JexGlyphInk> _generic(',
      bluetoothStart,
    );
    expect(bluetoothStart, isNonNegative);
    expect(bluetoothEnd, greaterThan(bluetoothStart));
    final bluetooth = geometrySource.substring(bluetoothStart, bluetoothEnd);
    expect(bluetooth, contains('JexGlyphInk.stroke(_line('));
    expect(bluetooth, isNot(contains('progress')));
    expect(bluetooth, isNot(contains('activity')));
    expect(bluetooth, isNot(contains('_arc(')));
    expect(
      JexIconSpec.of(JexAnimatedIconKind.bluetooth).motion,
      JexGlyphMotion.none,
    );
  });
  test(
    'Fan Speed gauge retargets smoothly and fades its motion on state changes',
    () {
      final source = File('lib/jex_animated_icon.dart').readAsStringSync();
      final stateStart = source.indexOf('class _JexAnimatedIconState');
      final painterStart = source.indexOf(
        'class _JexIconPainter extends CustomPainter {',
      );
      final state = source.substring(stateStart, painterStart);
      final painter = source.substring(painterStart);
      final paintStart = painter.indexOf(
        'void paint(Canvas canvas, Size size)',
      );
      final geometry = File('lib/jex_icon_geometry.dart').readAsStringSync();
      final speedStart = geometry.indexOf('List<JexGlyphInk> _speed(');
      final speedEnd = geometry.indexOf('List<JexGlyphInk> _led(', speedStart);
      expect(paintStart, isNonNegative);
      expect(speedStart, isNonNegative);
      expect(speedEnd, greaterThan(speedStart));
      final speed = geometry.substring(speedStart, speedEnd);
      expect(
        state,
        contains(
          'late final AnimationController speedLevelTransitionController;',
        ),
      );
      expect(state, contains('final current = _currentSpeedLevel();'));
      expect(
        state,
        contains('speedLevelTransitionController.forward(from: 0)'),
      );
      expect(state, contains('Duration(milliseconds: 420)'));
      expect(state, contains('Duration(milliseconds: 520)'));
      // The gauge states its angle law once: 240 degrees from 150, scaled by level.
      expect(speed, contains('const start = 150.0;'));
      expect(speed, contains('const sweep = 240.0;'));
      expect(speed, contains('final needleAngle = start + sweep * safeLevel;'));
      expect(speed, contains('final safeLevel = state.valueKnown'));
      expect(speed, contains('_line(12, 12, tip.dx, tip.dy)'));
      expect(speed, isNot(contains('glintStart')));
      expect(speed, isNot(contains('jexFanSpeedNeedleWobble')));
      expect(speed, isNot(contains('progress')));
    },
  );
  test(
    'Integrated indicator animation preserves seamless phase transitions',
    () {
      final animationSource = File('lib/jex_animated_icon.dart')
          .readAsStringSync();
      final stateStart = animationSource.indexOf('class _JexAnimatedIconState');
      final stateEnd = animationSource.indexOf(
        'class _JexIconPainter',
        stateStart,
      );
      expect(stateStart, isNonNegative);
      expect(stateEnd, greaterThan(stateStart));
      final state = animationSource.substring(stateStart, stateEnd);
      expect(state, contains('unawaited(_animateActivityTransition(true));'));
      expect(
        state,
        contains(
          'late final AnimationController activityTransitionController;',
        ),
      );
      expect(
        state,
        contains(
          'late final AnimationController speedLevelTransitionController;',
        ),
      );
      expect(state, contains('Duration(milliseconds: active ? 360 : 440)'));
      expect(state, contains('Curves.easeInOutCubic'));
      expect(state, contains('unawaited(_coastFanToStop());'));
    },
  );

  test('Temperature tab does not expose a global reset action', () {
    final source = File('lib/main.dart').readAsStringSync();
    final settings = File('lib/app_settings.dart').readAsStringSync();

    expect(source, isNot(contains('_resetTemperatureSettings')));
    expect(source, isNot(contains("JexText.of('resetTemperature'")));
    expect(settings, isNot(contains("'resetTemperature'")));

    // Command ACK classification is separate from the removed Temperature UI action.
    final commandContract = File('lib/p1_command_contract.dart')
        .readAsStringSync();
    expect(
      commandContract,
      contains("if (c == 'RESET:TEMPERATURE') return 'RESET_TEMPERATURE';"),
    );
  });
  test('Peltier safety action keeps a reachable Cancel and a full-width primary target', () {
    final source = File('lib/main.dart').readAsStringSync();
    final methodStart = source.indexOf(
      'Future<void> _togglePeltier(bool enabled)',
    );
    final dialogEnd = source.indexOf(
      'if (approved != true) return;',
      methodStart,
    );
    expect(methodStart, isNonNegative);
    expect(dialogEnd, greaterThan(methodStart));
    final dialog = source.substring(methodStart, dialogEnd);
    expect(dialog, contains('height: 48'));
    expect(dialog, contains('minimumSize: const Size.fromHeight(48)'));
    expect(dialog, contains('Navigator.pop(dialogContext, false)'));
    expect(dialog, contains('Navigator.pop(dialogContext, true)'));
    expect(dialog, contains('barrierDismissible: true'));
  });

  test('Android notifications use JE X FYZ branding and meaningful foreground text', () {
    final activity = File(
      'android/app/src/main/kotlin/com/horizontalzzz/jexfyz/MainActivity.kt',
    ).readAsStringSync();
    final appSource = File('lib/main.dart').readAsStringSync();
    final bleService = File(
      'android/app/src/main/kotlin/com/horizontalzzz/jexfyz/JeForegroundService.kt',
    ).readAsStringSync();
    final floatingService = File(
      'android/app/src/main/kotlin/com/horizontalzzz/jexfyz/FloatingMonitorService.kt',
    ).readAsStringSync();
    final helper = File(
      'android/app/src/main/kotlin/com/horizontalzzz/jexfyz/JexNotificationUtils.kt',
    ).readAsStringSync();
    final icon = File('android/app/src/main/res/drawable/ic_notification.xml')
        .readAsStringSync();

    expect(activity, contains('setJexNotificationBranding(this)'));
    expect(activity, contains('jexNotificationContentIntent(this, id)'));
    expect(
      activity,
      contains('result.success(requestNotificationPermission(language))'),
    );
    expect(helper, contains('setSmallIcon(R.drawable.ic_notification)'));
    expect(helper, isNot(contains('R.drawable.jexfyzicon')));
    expect(helper, isNot(contains('setLargeIcon')));
    expect(icon, contains('Bold JE monogram'));
    expect(icon, contains('android:pathData='));
    expect(icon, contains('M2,3 H10'));
    expect(icon, isNot(contains('Legacy monochrome X resource retained')));
    expect(bleService, contains('Bluetooth connected · device session active'));
    expect(bleService, contains('Bluetooth terhubung · sesi perangkat aktif'));
    expect(floatingService, contains('Floating Monitor is active.'));
    expect(floatingService, contains('Monitor Melayang aktif.'));
    expect(
      floatingService,
      contains('Menampilkan status perangkat saat Monitor Melayang aktif.'),
    );
    expect(floatingService, contains('Monitor Melayang siap.'));
    expect(floatingService, contains('else "Floating Monitor"'));
    expect(icon, contains('android:fillColor="#FFFFFFFF"'));
    expect(
      appSource,
      contains(
        "JexText.of('bluetoothDisconnected', appLanguageNotifier.value)",
      ),
    );
  });

  test('Light and Dark themes use inverse semantic text contrast', () {
    final light = buildJexTheme(AppThemePreset.light);
    final dark = buildJexTheme(AppThemePreset.dark);

    expect(light.brightness, Brightness.light);
    expect(light.scaffoldBackgroundColor, const Color(0xFFEEF0F4));
    expect(light.colorScheme.surface, Colors.white);
    expect(light.colorScheme.onSurface, const Color(0xFF111318));
    expect(light.colorScheme.onSurfaceVariant, const Color(0xFF3F444D));
    expect(light.colorScheme.surfaceContainerHighest, const Color(0xFFE4E7EC));

    expect(dark.brightness, Brightness.dark);
    expect(dark.colorScheme.onSurface, const Color(0xFFF4F6FA));
    expect(dark.colorScheme.onSurfaceVariant, const Color(0xFF979DA8));
  });

  test('Default JE X FYZ theme is dark outside dashboard', () {
    final theme = buildJexTheme(AppThemePreset.defaultTheme);
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0F1013));
  });

  test('Home NOTIFY displays one sentence for each latest confirmed control change', () {
    expect(
      homeNotifyForTelemetryChange(
        key: 'ADAPTIVE',
        previousValue: 'OFF',
        currentValue: 'ON',
        language: AppLanguage.english,
      ),
      'Adaptive Mode active.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'VOLTAGE',
        previousValue: '12V',
        currentValue: '5V',
        language: AppLanguage.english,
      ),
      'Voltage set to 5V.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'SAFETY',
        previousValue: 'LOCKED',
        currentValue: 'OK',
        language: AppLanguage.english,
      ),
      'Safety checks passed.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'FAN_SPEED',
        previousValue: '90',
        currentValue: '70',
        language: AppLanguage.english,
      ),
      'Fan speed reduced to 70%.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'FAN_SPEED',
        previousValue: '70',
        currentValue: '90',
        language: AppLanguage.english,
      ),
      'Fan speed increased to 90%.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'FAN_SPEED',
        previousValue: '70',
        currentValue: '70',
        language: AppLanguage.english,
      ),
      isNull,
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'RGB',
        previousValue: 'OFF',
        currentValue: 'ON',
        language: AppLanguage.indonesia,
      ),
      'LED menyala.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'BRIGHTNESS',
        previousValue: '35',
        currentValue: '80',
        language: AppLanguage.english,
      ),
      'LED brightness set to 80%.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'ADAPTIVE_CEILING',
        previousValue: '9V',
        currentValue: '12V',
        language: AppLanguage.english,
      ),
      'Adaptive voltage ceiling set to 12V.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'RGB_COLOR',
        previousValue: '#FF0000',
        currentValue: '#00FF00',
        language: AppLanguage.english,
      ),
      'LED color updated.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'HOT',
        previousValue: '38.0',
        currentValue: '38.5',
        language: AppLanguage.english,
      ),
      isNull,
    );
  });

  test('Home Notify promotes a live Hotside limit crossing over older command status', () {
    expect(parseHomeTemperatureCelsius('45.8'), 45.8);
    expect(parseHomeTemperatureCelsius('45.8 °C'), 45.8);
    expect(parseHomeTemperatureCelsius('--'), isNull);
    expect(homeHotsideLimitReached('44.9', hotLimit: 45), isFalse);
    expect(homeHotsideLimitReached('45.0', hotLimit: 45), isTrue);
    expect(
      homeHotsideLimitNotice(
        '45.8',
        hotLimit: 45,
        language: AppLanguage.english,
      ),
      'Hotside limit reached: 45.8 °C (limit 45 °C).',
    );
    expect(
      homeHotsideLimitNotice(
        '45.8',
        hotLimit: 45,
        language: AppLanguage.indonesia,
      ),
      'Batas suhu sisi panas tercapai: 45,8 °C (batas 45 °C).',
    );
    expect(isActiveHomeSafetyReason('HOTSIDE_PROTECTION'), isTrue);
    expect(isActiveHomeSafetyReason('PELTIER_SAFETY_LATCH'), isTrue);
    expect(isActiveHomeSafetyReason('NTC_ERROR'), isTrue);
    expect(isActiveHomeSafetyReason('VOLTAGE_FORCE_FAILED'), isTrue);
    expect(isActiveHomeSafetyReason('ADAPTIVE_ACTIVE'), isFalse);
    expect(isActiveHomeSafetyReason('VOLTAGE_TRANSITION'), isFalse);
    expect(isActiveHomeSafetyReason('FAN_REQUIRED'), isFalse);
    expect(isActiveHomeSafetyReason('NONE'), isFalse);
    expect(isActiveHomeSafetyReason('WAITING_FOR_NTC'), isFalse);
  });

  test('Stored Home Notify strings are re-localized when the app language changes', () {
    expect(
      JexText.relocalize('LED mode updated.', AppLanguage.indonesia),
      'Mode LED diperbarui.',
    );
    expect(
      JexText.relocalize('Mode LED diperbarui.', AppLanguage.english),
      'LED mode updated.',
    );
    expect(
      relocalizeHomeNotifyMessage('Voltage set to 12V.', AppLanguage.indonesia),
      'Tegangan diatur ke 12V.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Peltier dikunci demi keselamatan. Turunkan suhu sisi panas hingga ≤ 44 °C, lalu coba lagi.',
        AppLanguage.english,
      ),
      'Peltier is locked for safety. Cool Hotside to ≤ 44 °C, then try again.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Peltier is locked for safety. Cool Hotside to ≤ 44 °C, then try again.',
        AppLanguage.indonesia,
      ),
      'Peltier dikunci demi keselamatan. Turunkan suhu sisi panas hingga ≤ 44 °C, lalu coba lagi.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Peltier dikunci demi keselamatan. Turunkan suhu sisi panas hingga ≤ 44 °C, lalu coba lagi.',
        AppLanguage.english,
      ),
      'Peltier is locked for safety. Cool Hotside to ≤ 44 °C, then try again.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Profil Adaptif diatur ke Sisi panas.',
        AppLanguage.english,
      ),
      'Adaptive profile set to Hotside.',
    );
    expect(
      homeNotifyForTelemetryChange(
        key: 'ADAPTIVE_PROFILE',
        previousValue: 'BATTERY',
        currentValue: 'HOTSIDE',
        language: AppLanguage.indonesia,
      ),
      'Profil Adaptif diatur ke Sisi Panas.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Batas suhu sisi panas diatur ke 45 °C.',
        AppLanguage.english,
      ),
      'Hotside temperature limit set to 45 °C.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Kecepatan kipas diturunkan ke 70%.',
        AppLanguage.english,
      ),
      'Fan speed reduced to 70%.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Kecerahan LED diatur ke 80%.',
        AppLanguage.english,
      ),
      'LED brightness set to 80%.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Batas suhu sisi panas tercapai: 45,8 °C (batas 45 °C).',
        AppLanguage.english,
      ),
      'Hotside limit reached: 45.8 °C (limit 45 °C).',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Kecepatan kipas diatur ke 80%.',
        AppLanguage.english,
      ),
      'Fan speed set to 80%.',
    );
    expect(
      relocalizeHomeNotifyMessage(
        'Pembaruan firmware selesai • Online • V2.5',
        AppLanguage.english,
      ),
      'Firmware update completed • Online • V2.5',
    );
    final source = File('lib/main.dart').readAsStringSync();
    expect(
      source,
      contains(
        'appLanguageNotifier.addListener(_handleLanguagePreferenceChanged)',
      ),
    );
    expect(
      source,
      contains(
        'appLanguageNotifier.removeListener(_handleLanguagePreferenceChanged)',
      ),
    );
    expect(source, contains('_homeNotifyRevision != expectedRevision'));
    expect(source, isNot(contains('homeCoolingStatusSummary(')));
    expect(
      source,
      contains('homeHotsideLimitReached(hotsideTemp, hotLimit: hotLimit)'),
    );
  });

  test(
    'Adaptive voltage recovery waiting reason has actionable bilingual copy',
    () {
      expect(
        localizedNotifyReason(
          'ADAPTIVE_RECOVERY_WAIT',
          hotLimit: 45,
          language: AppLanguage.english,
        ),
        'Adaptive Mode is waiting for voltage recovery to stabilize.',
      );
      expect(
        localizedNotifyReason(
          'ADAPTIVE_RECOVERY_WAIT',
          hotLimit: 45,
          language: AppLanguage.indonesia,
        ),
        'Mode Adaptif menunggu hingga pemulihan tegangan stabil.',
      );
      expect(
        normalizeHomeNotifyText(
          'ADAPTIVE_RECOVERY_WAIT',
          hotLimit: 45,
          language: AppLanguage.english,
        ),
        'Adaptive Mode is waiting for voltage recovery to stabilize.',
      );
    },
  );

  test('Home Notify localizes safety reasons and never exposes internal tokens', () {
    final englishSafety = normalizeHomeNotifyText(
      'The device did not confirm the Peltier change. PELTIER_SAFETY_LATCH',
      hotLimit: 45,
      language: AppLanguage.english,
    );
    final indonesiaSafety = normalizeHomeNotifyText(
      'Perangkat belum mengonfirmasi perubahan Peltier. PELTIER_SAFETY_LATCH',
      hotLimit: 45,
      language: AppLanguage.indonesia,
    );
    expect(
      englishSafety,
      'Peltier is locked for safety. Cool Hotside to ≤ 44 °C, then try again.',
    );
    expect(
      indonesiaSafety,
      'Peltier dikunci demi keselamatan. Turunkan suhu sisi panas hingga ≤ 44 °C, lalu coba lagi.',
    );
    expect(englishSafety, isNot(contains('PELTIER_SAFETY_LATCH')));
    expect(indonesiaSafety, isNot(contains('PELTIER_SAFETY_LATCH')));

    expect(
      normalizeHomeNotifyText(
        'The device did not confirm the voltage change.',
        hotLimit: 45,
        language: AppLanguage.english,
      ),
      'Voltage change not confirmed. Check device status.',
    );
    expect(
      normalizeHomeNotifyText(
        'Perangkat belum mengonfirmasi perubahan tegangan.',
        hotLimit: 45,
        language: AppLanguage.indonesia,
      ),
      'Perubahan tegangan belum terkonfirmasi. Periksa status perangkat.',
    );
    expect(
      normalizeHomeNotifyText(
        'Adaptive change not confirmed. Check device status.',
        hotLimit: 45,
        language: AppLanguage.english,
      ),
      'Adaptive Mode change was not confirmed. Check device status.',
    );
    expect(
      normalizeHomeNotifyText(
        'Adaptive change failed. Check device status.',
        hotLimit: 45,
        language: AppLanguage.indonesia,
      ),
      'Perubahan Mode Adaptif gagal. Periksa status perangkat.',
    );
    expect(
      normalizeHomeNotifyText(
        'VOLTAGE_GUARD_OR_BUSY',
        hotLimit: 45,
        language: AppLanguage.indonesia,
      ),
      'Kontrol tegangan sedang sibuk. Coba lagi sebentar.',
    );
    expect(
      normalizeHomeNotifyText(
        'UNRECOGNIZED_INTERNAL_REASON',
        hotLimit: 45,
        language: AppLanguage.english,
      ),
      'Check the device connection, then try again.',
    );
    expect(
      normalizeHomeNotifyText(
        'Change not confirmed. UNKNOWN_INTERNAL_CODE',
        hotLimit: 45,
        language: AppLanguage.indonesia,
      ),
      'Perintah belum terkonfirmasi. Periksa status perangkat.',
    );
  });

  test('Home Notify section labels are concise and localized', () {
    expect(JexText.of('notify', AppLanguage.english), 'STATUS');
    expect(JexText.of('notify', AppLanguage.indonesia), 'STATUS');
    expect(JexText.of('notifyBluetooth', AppLanguage.english), 'CONNECTION');
    expect(JexText.of('notifyBluetooth', AppLanguage.indonesia), 'KONEKSI');
    expect(JexText.of('notifySync', AppLanguage.english), 'SYNC');
    expect(JexText.of('notifySync', AppLanguage.indonesia), 'SINKRONISASI');
    expect(JexText.of('notifyWarning', AppLanguage.english), 'WARNING');
    expect(JexText.of('notifyWarning', AppLanguage.indonesia), 'PERINGATAN');
    expect(JexText.of('notifyError', AppLanguage.english), 'ERROR');
    expect(JexText.of('notifyError', AppLanguage.indonesia), 'ERROR');
  });

  test(
    'Home Notify connection and action copy stays concise in both languages',
    () {
      expect(
        JexText.of('bluetoothDisconnected', AppLanguage.english),
        'Device disconnected.',
      );
      expect(
        JexText.of('bluetoothDisconnected', AppLanguage.indonesia),
        'Perangkat terputus.',
      );
      expect(
        JexText.of('connectionReady', AppLanguage.english),
        'Connection established.',
      );
      expect(
        JexText.of('connectionReady', AppLanguage.indonesia),
        'Koneksi berhasil dibuat.',
      );
      expect(
        JexText.of('modeUpdated', AppLanguage.english),
        'LED mode updated.',
      );
      expect(
        JexText.of('modeUpdated', AppLanguage.indonesia),
        'Mode LED diperbarui.',
      );
      expect(
        JexText.of('brightnessUpdated', AppLanguage.english),
        'LED brightness updated.',
      );
      expect(
        JexText.of('brightnessUpdated', AppLanguage.indonesia),
        'Kecerahan LED diperbarui.',
      );
      expect(
        JexText.of('colorUpdated', AppLanguage.english),
        'LED color updated.',
      );
      expect(
        JexText.of('colorUpdated', AppLanguage.indonesia),
        'Warna LED diperbarui.',
      );

      final source = File('lib/main.dart').readAsStringSync();
      final start = source.indexOf('void _notifyCommandAccepted(');
      final end = source.indexOf('String _notifyStateLabel()', start);
      expect(start, isNonNegative);
      expect(end, greaterThan(start));
      final accepted = source.substring(start, end);
      expect(
        RegExp(
          r'homeFanSpeedChangedNotice\s*\(\s*previousFanSpeed\s*,\s*requested\s*,\s*language:\s*lang\s*,?\s*\)',
        ).hasMatch(accepted),
        isTrue,
      );
      expect(
        RegExp(
          r"JexText\.phrase\s*\(\s*'Hotside temperature limit set to '\s*,\s*'Batas suhu sisi panas diatur ke '\s*,\s*lang\s*,?\s*\)",
        ).hasMatch(accepted),
        isTrue,
      );
      expect(
        RegExp(
          r"JexText\.phrase\s*\(\s*'5V battery limit updated\.'\s*,\s*'Batas baterai 5V diperbarui\.'\s*,\s*lang\s*,?\s*\)",
        ).hasMatch(accepted),
        isTrue,
      );
      expect(
        RegExp(
          r"JexText\.phrase\s*\(\s*'12V battery limit updated\.'\s*,\s*'Batas baterai 12V diperbarui\.'\s*,\s*lang\s*,?\s*\)",
        ).hasMatch(accepted),
        isTrue,
      );
    },
  );

  test('Localized Notify error detection is language-aware', () {
    expect(isNotifyErrorMessage('Voltage change failed.'), isTrue);
    expect(isNotifyErrorMessage('Perubahan tegangan gagal.'), isTrue);
    expect(
      isNotifyErrorMessage('The device did not confirm the Peltier change.'),
      isTrue,
    );
    expect(
      isNotifyErrorMessage('Perubahan Peltier belum terkonfirmasi.'),
      isTrue,
    );
    expect(isNotifyErrorMessage('System ready.'), isFalse);
    expect(isNotifyErrorMessage('Sistem siap.'), isFalse);
  });

  test('Reset reason POWER_ON is not shown as a user-facing reset event', () {
    expect(isUserVisibleResetReason('POWER_ON'), isFalse);
    expect(isUserVisibleResetReason('POWERON'), isFalse);
    expect(isUserVisibleResetReason('BROWNOUT'), isTrue);
  });

  test('Reset reason sentinel is not a user-facing event', () {
    expect(isUserVisibleResetReason('UNAVAILABLE_CORE_3_3_7'), isFalse);
    expect(isUserVisibleResetReason('POWERON'), isFalse);
    expect(isUserVisibleResetReason('UNKNOWN'), isFalse);
    expect(isUserVisibleResetReason('BROWNOUT'), isTrue);
  });

  test(
    'Home Light Mode metric accents meet WCAG 4.5:1 on the active surface',
    () {
      final light = buildJexTheme(AppThemePreset.light);
      final accents = <Color>[
        jexThermalBatteryColor('25'),
        jexThermalBatteryColor('35'),
        jexThermalBatteryColor('40'),
        jexHotsideTemperatureColor('25', hotLimit: 45),
        jexHotsideTemperatureColor('37', hotLimit: 45),
        jexHotsideTemperatureColor('45', hotLimit: 45),
        jexVoltageIndicatorColor('5V'),
        jexVoltageIndicatorColor('9V'),
        jexVoltageIndicatorColor('12V'),
        const Color(0xFFC05BFF),
        const Color(0xFFFFCD38),
      ];

      for (final accent in accents) {
        final foreground = lightThemeAccentText(
          accent,
          background: light.colorScheme.surface,
        );
        expect(
          jexContrastRatio(foreground, light.colorScheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'Home accent $accent must remain readable in Light Mode.',
        );
      }
    },
  );

  test('Light Theme Home metric value role uses dark semantic accent', () {
    const semantic = Color(0xFF4DE7B7);
    final safe = lightThemeAccentText(semantic);
    expect(safe, isNot(semantic));
    expect(safe.computeLuminance(), lessThan(semantic.computeLuminance()));
    expect(safe.red, greaterThanOrEqualTo(0));
    expect(safe.green, greaterThanOrEqualTo(0));
    expect(safe.blue, greaterThanOrEqualTo(0));
  });

  test(
    'Light Theme semantic accent text reduces luminance for bright surfaces',
    () {
      const cyan = Color(0xFF4DE7B7);
      final textColor = lightThemeAccentText(cyan);
      expect(textColor.computeLuminance(), lessThan(cyan.computeLuminance()));
    },
  );

  test('Light theme keeps accent roles visually available for colorful metric cards', () {
    final light = buildJexTheme(AppThemePreset.light);
    expect(light.colorScheme.primary.computeLuminance(), greaterThan(0.20));
    expect(light.colorScheme.onSurface.computeLuminance(), lessThan(0.05));
    expect(light.colorScheme.outlineVariant, isNot(light.colorScheme.surface));
  });

  test('Light theme keeps neutral surfaces and reserved accent roles', () {
    final light = buildJexTheme(AppThemePreset.light);
    expect(light.colorScheme.surface, isNot(light.colorScheme.primary));
    expect(
      light.colorScheme.surfaceContainerHighest,
      isNot(light.colorScheme.primary),
    );
    expect(light.colorScheme.outlineVariant, isNot(light.colorScheme.primary));
    expect(light.colorScheme.onSurface.computeLuminance(), lessThan(0.05));
    expect(
      light.colorScheme.onSurfaceVariant.computeLuminance(),
      lessThan(0.10),
    );
  });

  test('Light theme uses dark high-contrast semantic text', () {
    final theme = buildJexTheme(AppThemePreset.light);
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFEEF0F4));
    expect(theme.colorScheme.onSurface, const Color(0xFF111318));
    expect(theme.colorScheme.onSurfaceVariant, const Color(0xFF3F444D));
  });

  test('Auto Connect stays passive until known cooler and Bluetooth are already ready', () {
    expect(
      canAutoConnect(
        autoConnectEnabled: true,
        knownRemoteId: null,
        bluetoothScanGranted: true,
        bluetoothConnectGranted: true,
        bluetoothAdapterOn: true,
        legacyLocationReady: true,
      ),
      isFalse,
    );
    expect(
      canAutoConnect(
        autoConnectEnabled: true,
        knownRemoteId: 'AA:BB:CC:DD:EE:FF',
        bluetoothScanGranted: true,
        bluetoothConnectGranted: true,
        bluetoothAdapterOn: false,
        legacyLocationReady: true,
      ),
      isFalse,
    );
    expect(
      canAutoConnect(
        autoConnectEnabled: true,
        knownRemoteId: 'AA:BB:CC:DD:EE:FF',
        bluetoothScanGranted: true,
        bluetoothConnectGranted: true,
        bluetoothAdapterOn: true,
        legacyLocationReady: true,
      ),
      isTrue,
    );
  });

  test('New default Auto Connect preference is Manual', () {
    expect(const AppSettings().autoConnect, isFalse);
    final parsed = AppSettings.fromJson('{"language":"english"}');
    expect(parsed.autoConnect, isFalse);
  });

  test('Default Settings theme stays dark', () {
    final theme = buildJexTheme(AppThemePreset.defaultTheme);
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0F1013));
  });

  test('Home tabs keep compact 38-dp pills inside 48-dp touch targets without a divider', () {
    final source = File('lib/main.dart').readAsStringSync();
    final homeSource = File('lib/dashboard_home_tab.dart').readAsStringSync();
    expect(source, contains("part 'dashboard_home_tab.dart';"));
    expect(homeSource, contains("part of 'main.dart';"));
    final homeStart = homeSource.indexOf(
      'Widget _buildHomeArea(double height) {',
    );
    expect(homeStart, isNonNegative);
    final home = homeSource.substring(homeStart);
    final headerHeight = home.indexOf('height: 48,');
    final headerStart = home.lastIndexOf('SizedBox(', headerHeight);
    final headerEnd = home.indexOf('const SizedBox(height: 2),', headerHeight);
    expect(headerHeight, isNonNegative);
    expect(headerStart, isNonNegative);
    expect(headerEnd, greaterThan(headerStart));
    final header = home.substring(headerStart, headerEnd);
    expect(
      RegExp(
        r'BoxConstraints\.tightFor\s*\(\s*width:\s*48,\s*height:\s*48\s*,?\s*\)',
      ).allMatches(header).length,
      2,
    );
    expect(header, contains('size: 25'));

    final tabStart = source.indexOf('Widget _tab(String title, int index) {');
    final tabEnd = source.indexOf('Color _dashboardTopColor()', tabStart);
    expect(tabStart, isNonNegative);
    expect(tabEnd, greaterThan(tabStart));
    final tab = source.substring(tabStart, tabEnd);
    expect(tab, contains('return Expanded('));
    expect(tab, contains('SizedBox.expand('));
    expect(JexLayoutTokens.homeTabPillHeight, 38.0);
    expect(tab, contains('height: JexLayoutTokens.homeTabPillHeight'));
    expect(tab, contains('width: double.infinity'));
    expect(
      tab,
      contains('final selectTab = () => setState(() => tabIndex = index);'),
    );
    expect(
      RegExp(r'onTap: selectTab').allMatches(tab).length,
      2,
      reason:
          'Semantics and InkWell must share the same tab selection callback.',
    );
    expect(tab, contains('button: true,'));
    expect(tab, contains('selected: selected,'));

    final dashboardStart = source.indexOf(
      'const homeHeight = JexLayoutTokens.homeCanvasHeight;',
    );
    final menuStart = source.indexOf('height: 48,', dashboardStart);
    final contentCall = source.indexOf('child: _buildTabContent()', menuStart);
    final contentStart = source.lastIndexOf('Expanded(', contentCall);
    expect(dashboardStart, isNonNegative);
    expect(menuStart, greaterThan(dashboardStart));
    expect(contentCall, greaterThan(menuStart));
    expect(contentStart, greaterThan(menuStart));
    final tabBoundary = source.substring(menuStart, contentStart);
    expect(tabBoundary, contains('const SizedBox(height: 8),'));
    expect(tabBoundary, isNot(contains('Divider(')));
    expect(
      containsDartFragment(tabBoundary, "_tab(JexText.of('voltage'"),
      isTrue,
    );
    expect(
      containsDartFragment(tabBoundary, "_tab(JexText.of('temperature'"),
      isTrue,
    );

    expect(source, contains("part 'dashboard_temperature_tab.dart';"));
    final temperatureSource = File('lib/dashboard_temperature_tab.dart')
        .readAsStringSync();
    expect(temperatureSource, contains("part of 'main.dart';"));
    expect(
      source,
      contains(
        "this._buildTemperatureTab(key: const ValueKey('temperature-tab'))",
      ),
    );
    final temperatureStart = temperatureSource.indexOf(
      'Widget _temperatureButton(',
    );
    final temperatureEnd = temperatureSource.indexOf(
      'Widget _lockedZoneRow(',
      temperatureStart,
    );
    expect(temperatureStart, isNonNegative);
    expect(temperatureEnd, greaterThan(temperatureStart));
    final temperatureButton = temperatureSource.substring(
      temperatureStart,
      temperatureEnd,
    );
    expect(
      temperatureButton,
      contains('width: JexLayoutTokens.minimumTouchTarget'),
    );
    expect(
      temperatureButton,
      contains('height: JexLayoutTokens.minimumTouchTarget'),
    );
    expect(temperatureButton, contains('MergeSemantics('));
    expect(temperatureButton, contains('label: semanticLabel'));
    expect(temperatureButton, contains('button: true'));
    expect(temperatureButton, contains('enabled: enabled'));
    expect(temperatureButton, contains('width: 34'));
    expect(temperatureButton, contains('height: 34'));
    expect(temperatureButton, contains('required String semanticLabel'));
  });
  test(
    'Connection device row preserves the advertised JE X FYZ Bluetooth name',
    () {
      final connection = File('lib/connection_sheet.dart').readAsStringSync();
      final start = connection.indexOf('class _ConnectionSheetContentState');
      expect(start, isNonNegative);
      final sheet = connection.substring(start);

      expect(sheet, contains('connectionDeviceDisplayName('));
      expect(
        connection,
        contains('advertisedName: result.advertisementData.advName'),
      );
      expect(sheet, contains("fallback: JexText.of('device', lang)"));
      expect(
        connection,
        isNot(contains("name.trim().toLowerCase() == 'je x fyz'")),
      );
    },
  );
  test(
    'Connection sheet filters with the service UUID injected by Dashboard',
    () {
      final source = File('lib/connection_sheet.dart').readAsStringSync();
      final serviceMatch = source.indexOf('uuid.toString().toLowerCase() ==');
      expect(serviceMatch, isNonNegative);
      final serviceMatchEnd = source.indexOf(',', serviceMatch);
      expect(serviceMatchEnd, greaterThan(serviceMatch));
      final filter = source.substring(serviceMatch, serviceMatchEnd);
      expect(filter, contains('widget.serviceUuid'));
      expect(filter, isNot(contains('== serviceUuid')));
    },
  );

  test('Connection status polling is lifecycle-aware and prevents overlapping native reads', () {
    final source = File('lib/connection_sheet.dart').readAsStringSync();
    final start = source.indexOf('class _ConnectionSheetContentState');
    final end = source.indexOf('Future<int> _getAndroidSdkInt', start);
    expect(start, isNonNegative);
    expect(end, greaterThan(start));
    final sheet = source.substring(start, end);
    expect(sheet, contains('Duration(seconds: 3)'));
    expect(sheet, contains('_statusRefreshInFlight'));
    expect(sheet, contains('WidgetsBindingObserver'));
    expect(sheet, isNot(contains('Duration(milliseconds: 650)')));
  });
}
