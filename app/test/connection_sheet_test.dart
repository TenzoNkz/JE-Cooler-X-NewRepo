import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/connection_sheet.dart';

void main() {
  testWidgets(
    'connected popup shows the active device and disconnects only on explicit tap',
    (tester) async {
      var scanRequests = 0;
      var disconnectRequests = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => SizedBox(
                        height: 520,
                        child: ConnectionSheetContent(
                          connected: true,
                          connectedDeviceName: 'JE X FYZ',
                          onDisconnect: () async {
                            disconnectRequests++;
                          },
                          onScan: () async {
                            scanRequests++;
                            return true;
                          },
                          onConnect: (_) async {},
                          onDeviceSelected: () {},
                          onOpenBluetoothSettings: () async {},
                          onOpenLocationSettings: () async {},
                          serviceUuid: '0000abcd-0000-1000-8000-00805f9b34fb',
                        ),
                      ),
                    );
                  },
                  child: const Text('Open connection'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open connection'));
      await tester.pumpAndSettle();

      expect(find.text('CONNECTED'), findsOneWidget);
      expect(find.text('JE X FYZ'), findsOneWidget);
      expect(find.text('Device connected.'), findsOneWidget);
      expect(find.text('Devices'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'CONNECTED: JE X FYZ',
        ),
        findsOneWidget,
      );
      expect(scanRequests, 0);
      expect(disconnectRequests, 0);

      final disconnect = find.byKey(
        const ValueKey<String>('connection-disconnect'),
      );
      expect(disconnect, findsOneWidget);
      expect(find.byType(OutlinedButton), findsOneWidget);

      await tester.tap(disconnect);
      await tester.pumpAndSettle();

      expect(disconnectRequests, 1);
      expect(scanRequests, 0);
    },
  );
}
