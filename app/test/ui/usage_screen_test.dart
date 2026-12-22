import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/domain/usage_analytics.dart';
import 'package:je_cooler_x/ui/screens/usage_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

void main() {
  testWidgets('usage screen states an empty window without inventing values',
      (tester) async {
    final harness = await pumpJeApp(tester);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: UsageScreen(controller: harness.controller),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Usage history'), findsOneWidget);
    expect(find.text('LATEST'), findsOneWidget);
    expect(find.text('--'), findsWidgets);

    // Coverage and the empty-state notice sit below the summary cards.
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Sessions'), findsOneWidget);
    expect(find.textContaining('No samples in this window yet'), findsOneWidget);
    // Nothing to clear yet.
    final clearButton = tester.widget<IconButton>(find.byType(IconButton).first);
    expect(clearButton.onPressed, isNull);
  });

  testWidgets('usage screen charts firmware samples and reports coverage',
      (tester) async {
    final harness = await pumpJeApp(
      tester,
      initialValues: usageSamples(const [
        UsageSampleSeed(metric: 'HOT', value: '41.5', minutesAgo: 120),
        UsageSampleSeed(metric: 'HOT', value: '48.0', minutesAgo: 60),
        UsageSampleSeed(metric: 'HOT', value: '46.5', minutesAgo: 5),
        UsageSampleSeed(metric: 'VOLTAGE', value: '12.2', minutesAgo: 5, sessionId: 2),
      ]),
    );
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: UsageScreen(controller: harness.controller),
    ));
    await tester.pumpAndSettle();

    // Default metric is the hot side, so the summary reads the HOT samples.
    expect(find.text('LATEST'), findsOneWidget);
    expect(find.text('46.5'), findsOneWidget);
    expect(find.text('41.5'), findsOneWidget);
    expect(find.text('48.0'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Sessions with HOT data'), findsOneWidget);
    expect(find.text('1 (50%)'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 900));
    await tester.pumpAndSettle();

    // State metrics switch the chart to the on/off timeline.
    final fanChip = find.widgetWithText(ChoiceChip, 'Fan');
    await tester.ensureVisible(fanChip);
    await tester.pumpAndSettle();
    await tester.tap(fanChip);
    await tester.pumpAndSettle();
    expect(find.text('ON SHARE'), findsOneWidget);
    expect(find.text('No state history yet'), findsOneWidget);
  });

  testWidgets('clearing history requires an explicit confirmation', (tester) async {
    final harness = await pumpJeApp(
      tester,
      initialValues: usageSamples(const [
        UsageSampleSeed(metric: 'HOT', value: '42.0', minutesAgo: 30),
      ]),
    );
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: UsageScreen(controller: harness.controller),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();
    expect(find.text('Clear usage history?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await harness.controller.usageHistory(), isNotEmpty);

    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(await harness.controller.usageHistory(), isEmpty);
  });

  testWidgets('usage screen stays overflow-free at 320dp and 200% text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final harness = await pumpJeApp(
      tester,
      size: const Size(960, 2400),
      initialValues: usageSamples(const [
        UsageSampleSeed(metric: 'HOT', value: '41.0', minutesAgo: 200),
        UsageSampleSeed(metric: 'HOT', value: '43.0', minutesAgo: 90),
        UsageSampleSeed(metric: 'HOT', value: '45.0', minutesAgo: 10),
      ]),
    );
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: UsageScreen(controller: harness.controller),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final metric in UsageMetrics.all) {
      final chip = find.widgetWithText(ChoiceChip, UsageMetrics.label(metric));
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'metric $metric overflowed');
    }
  });
}
