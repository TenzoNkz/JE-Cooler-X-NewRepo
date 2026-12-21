/// Arbitration for passive rediscovery, one-shot discovery and the manual
/// connection sheet. Only one discovery path may own the current generation.
class BleScanCoordinator {
  int _generation = 0;
  int? _passive;
  int? _oneShot;
  bool _manualOpen = false;
  bool _manualSelected = false;
  bool _handoff = false;

  bool get isManualSheetOpen => _manualOpen;

  bool get manualDeviceSelected => _manualOpen && _manualSelected;

  void beginConnectionHandoff() {
    _handoff = true;
    invalidate();
  }

  void completeConnectionHandoff() {
    _handoff = false;
    invalidate();
  }

  int? beginPassiveAttempt() {
    if (_manualOpen || _handoff || _passive == _generation || _oneShot == _generation) {
      return null;
    }
    _passive = _generation;
    return _generation;
  }

  bool isPassiveCurrent(int token) =>
      !_manualOpen && !_handoff && token == _generation && _passive == token;

  void finishPassiveAttempt(int token) {
    if (_passive == token) _passive = null;
  }

  int? beginOneShotAttempt() {
    if (_manualOpen || _handoff || _passive == _generation || _oneShot == _generation) {
      return null;
    }
    _oneShot = _generation;
    return _generation;
  }

  bool isOneShotCurrent(int token) =>
      !_manualOpen && !_handoff && token == _generation && _oneShot == token;

  void finishOneShotAttempt(int token) {
    if (_oneShot == token) _oneShot = null;
  }

  void invalidate() {
    _generation++;
  }

  bool openManualSheet() {
    if (_manualOpen || _handoff) return false;
    _manualOpen = true;
    _manualSelected = false;
    invalidate();
    return true;
  }

  void markManualDeviceSelected() {
    if (_manualOpen) {
      _manualSelected = true;
      beginConnectionHandoff();
    }
  }

  bool closeManualSheet() {
    if (!_manualOpen) return false;
    final resumePassive = !_manualSelected;
    _manualOpen = false;
    _manualSelected = false;
    invalidate();
    return resumePassive;
  }
}
