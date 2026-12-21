/// Incremental decoder for the established newline and atomic SYNC wire frames.
sealed class P1FrameEvent {
  const P1FrameEvent();
}

class P1LineEvent extends P1FrameEvent {
  const P1LineEvent(this.value);

  final String value;
}

class P1SyncEvent extends P1FrameEvent {
  const P1SyncEvent(this.payload);

  final String payload;
}

class P1FrameDecoder {
  static const int maxBufferLength = 16000;
  static const String syncStart = '<SYNC_START>';
  static const String syncEnd = '<SYNC_END>';

  String _buffer = '';

  int get pendingCharacters => _buffer.length;

  void clear() {
    _buffer = '';
  }

  List<P1FrameEvent> addChunk(String chunk) {
    _buffer = _buffer + chunk;
    if (_buffer.length > maxBufferLength) {
      final latest = _buffer.lastIndexOf(syncStart);
      _buffer = latest >= 0 ? _buffer.substring(latest) : '';
    }
    final events = <P1FrameEvent>[];
    while (true) {
      final start = _buffer.indexOf(syncStart);
      if (start < 0) break;
      final end = _buffer.indexOf(syncEnd, start + syncStart.length);
      if (end < 0) break;
      for (final line in _buffer.substring(0, start).split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isNotEmpty) events.add(P1LineEvent(trimmed));
      }
      events.add(P1SyncEvent(_buffer.substring(start + syncStart.length, end)));
      _buffer = _buffer.substring(end + syncEnd.length);
    }
    while (true) {
      if (_buffer.contains(syncStart)) break;
      final newline = _buffer.indexOf('\n');
      if (newline < 0) break;
      final line = _buffer.substring(0, newline).trim();
      _buffer = _buffer.substring(newline + 1);
      if (line.isNotEmpty) events.add(P1LineEvent(line));
    }
    return events;
  }
}
