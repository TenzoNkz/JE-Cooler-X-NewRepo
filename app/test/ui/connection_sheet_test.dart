import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

Future<void> _openSheet(WidgetTester tester) async {
  await openSettings(tester);
  await tester.tap(find.byKey(const Key('settings-tile-bluetooth')));
  await tester.pumpAndSettle();
  final openButton = find.text('Open connection panel');
  await tester.scrollUntilVisible(
    openButton,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(openButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('connection sheet starts idle and never scans on its own', (tester) async {
    final harness = await pumpJeApp(tester, size: const Size(1080, 4200));
    await _openSheet(tester);

    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('No device selected'), findsOneWidget);
    expect(find.text('Scan for JE Cooler'), findsOneWidget);
    // No discovery until the owner asks for it.
    expect(harness.transport.scanCalls, 0);
    // No result row exists before a scan, so the address is never listed.
    expect(find.textContaining(testCooler.address), findsNothing);
  });

  testWidgets('scanning only starts on the explicit button and lists the cooler',
      (tester) async {
    final harness = await pumpJeApp(tester, size: const Size(1080, 4200));
    await _openSheet(tester);

    await tester.tap(find.text('Scan for JE Cooler'));
    await tester.pumpAndSettle();

    expect(harness.transport.scanCalls, 1);
    expect(find.text(testCooler.name), findsWidgets);
    expect(find.textContaining(testCooler.address), findsWidgets);
  });

  testWidgets('connecting from the sheet reaches the firmware READY state',
      (tester) async {
    final harness = await pumpJeApp(tester, size: const Size(1080, 4200));
    await _openSheet(tester);

    await tester.tap(find.text('Scan for JE Cooler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(harness.controller.state.sessionReady, isTrue);
    expect(find.text('READY'), findsOneWidget);
    expect(find.text('Disconnect'), findsOneWidget);
  });

  testWidgets('the sheet warns that bonding is not official authentication',
      (tester) async {
    await pumpJeApp(tester, size: const Size(1080, 4200));
    await _openSheet(tester);

    expect(
      find.textContaining('do not authenticate the official App'),
      findsWidgets,
    );
  });

  testWidgets('connection sheet stays overflow-free at 320dp and 200% text',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpJeApp(tester, size: const Size(960, 3000));
    await _openSheet(tester);
    expect(tester.takeException(), isNull);
  });
}
