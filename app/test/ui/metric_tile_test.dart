import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/design/je_tokens.dart';
import 'package:je_cooler_x/design/widgets/je_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

Future<void> _pumpTile(
  WidgetTester tester, {
  required String value,
  String? unit,
  bool unavailable = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: JeMetricTile(
          icon: PhosphorIconsRegular.lightning,
          label: 'MEASURED',
          value: value,
          unit: unit,
          unavailable: unavailable,
        ),
      ),
    ),
    // The tile flashes a new reading, so the frame has to settle before the
    // assertions run or the pending timer fails the test.
  ).then((_) => tester.pumpAndSettle());
}

void main() {
  group('JeMetricTile unit rendering', () {
    testWidgets('hides the unit beside a placeholder value', (tester) async {
      await _pumpTile(tester, value: '--', unit: 'V', unavailable: true);
      expect(find.text('V'), findsNothing);
      expect(find.text('--'), findsOneWidget);
    });

    testWidgets('hides the unit when the firmware value carries it', (
      tester,
    ) async {
      await _pumpTile(tester, value: '12V', unit: 'V');
      expect(find.text('12V'), findsOneWidget);
      expect(find.text('V'), findsNothing);
    });

    testWidgets('renders the unit beside a bare number', (tester) async {
      await _pumpTile(tester, value: '24', unit: '°C');
      expect(find.text('24'), findsOneWidget);
      expect(find.text('°C'), findsOneWidget);
    });
  });

  group('JeAccents.voltageFor', () {
    test('follows the predecessor rail accents', () {
      expect(JeAccents.voltageFor('5V'), JeAccents.voltage5);
      expect(JeAccents.voltageFor('9v'), JeAccents.voltage9);
      expect(JeAccents.voltageFor(' 12V '), JeAccents.voltage12);
    });

    test('falls back to the lowest manual rail when the rail is unknown', () {
      expect(JeAccents.voltageFor('--'), JeAccents.voltage5);
      expect(JeAccents.voltageFor('UNKNOWN'), JeAccents.voltage5);
      expect(JeAccents.voltageFor(''), JeAccents.voltage5);
    });

    test('the three rail accents are distinct', () {
      expect(
        {
          JeAccents.voltage5,
          JeAccents.voltage9,
          JeAccents.voltage12,
        }.length,
        3,
      );
    });
  });
}
