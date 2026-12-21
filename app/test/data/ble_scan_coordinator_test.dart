import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/data/ble/ble_scan_coordinator.dart';

void main() {
  group('BleScanCoordinator', () {
    test('allows exactly one passive attempt per generation', () {
      final coordinator = BleScanCoordinator();
      final token = coordinator.beginPassiveAttempt();
      expect(token, isNotNull);
      expect(coordinator.beginPassiveAttempt(), isNull);
      expect(coordinator.beginOneShotAttempt(), isNull);
      expect(coordinator.isPassiveCurrent(token!), isTrue);
      coordinator.finishPassiveAttempt(token);
      expect(coordinator.isPassiveCurrent(token), isFalse);
    });

    test('manual sheet blocks passive and one-shot discovery', () {
      final coordinator = BleScanCoordinator();
      expect(coordinator.openManualSheet(), isTrue);
      expect(coordinator.openManualSheet(), isFalse);
      expect(coordinator.beginPassiveAttempt(), isNull);
      expect(coordinator.beginOneShotAttempt(), isNull);
      expect(coordinator.isManualSheetOpen, isTrue);
    });

    test('selecting a manual device starts a handoff that invalidates tokens', () {
      final coordinator = BleScanCoordinator();
      final token = coordinator.beginPassiveAttempt()!;
      coordinator.openManualSheet();
      coordinator.markManualDeviceSelected();
      expect(coordinator.manualDeviceSelected, isTrue);
      expect(coordinator.isPassiveCurrent(token), isFalse);
      expect(coordinator.beginOneShotAttempt(), isNull);
    });

    test('closing without a selection resumes passive discovery', () {
      final coordinator = BleScanCoordinator();
      coordinator.openManualSheet();
      expect(coordinator.closeManualSheet(), isTrue);
      expect(coordinator.beginPassiveAttempt(), isNotNull);
    });

    test('closing after a selection does not resume passive discovery', () {
      final coordinator = BleScanCoordinator();
      coordinator.openManualSheet();
      coordinator.markManualDeviceSelected();
      coordinator.completeConnectionHandoff();
      expect(coordinator.closeManualSheet(), isFalse);
    });

    test('handoff invalidates in-flight attempts', () {
      final coordinator = BleScanCoordinator();
      final token = coordinator.beginOneShotAttempt()!;
      coordinator.beginConnectionHandoff();
      expect(coordinator.isOneShotCurrent(token), isFalse);
      coordinator.completeConnectionHandoff();
      expect(coordinator.beginOneShotAttempt(), isNotNull);
    });
  });
}
