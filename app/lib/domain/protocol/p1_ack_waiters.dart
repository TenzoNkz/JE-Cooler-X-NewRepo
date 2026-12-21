import 'dart:async';

/// One queued ACK expectation for a P1 command item.
class P1AckWaiter {
  P1AckWaiter(this.item);

  final String item;
  final Completer<String> _result = Completer<String>();

  Future<String> get future => _result.future;

  bool get isCompleted => _result.isCompleted;

  void complete(String reason) {
    if (!_result.isCompleted) _result.complete(reason);
  }
}

/// FIFO ACK queues per command item, matching the established P1 ordering.
class P1AckWaiters {
  final Map<String, List<P1AckWaiter>> _queues = <String, List<P1AckWaiter>>{};

  P1AckWaiter register(String item) {
    final waiter = P1AckWaiter(item);
    _queues.putIfAbsent(item, () => <P1AckWaiter>[]).add(waiter);
    return waiter;
  }

  Future<String> waitFor(P1AckWaiter waiter, {int timeoutMillis = 3000}) async {
    try {
      return await waiter.future.timeout(Duration(milliseconds: timeoutMillis));
    } on TimeoutException {
      cancel(waiter, 'TIMEOUT');
      return 'TIMEOUT';
    }
  }

  bool cancel(P1AckWaiter waiter, [String reason = 'CANCELLED']) {
    final queue = _queues[waiter.item];
    if (queue == null) return false;
    final removed = queue.remove(waiter);
    if (queue.isEmpty) _queues.remove(waiter.item);
    if (removed) waiter.complete(reason);
    return removed;
  }

  bool completeNext(String item, String reason) {
    final queue = _queues[item];
    if (queue == null || queue.isEmpty) return false;
    final waiter = queue.removeAt(0);
    if (queue.isEmpty) _queues.remove(item);
    if (waiter.isCompleted) return false;
    waiter.complete(reason);
    return true;
  }

  int completeAll(String reason) {
    final all = _queues.values.expand((queue) => queue).toList();
    _queues.clear();
    for (final waiter in all) {
      waiter.complete(reason);
    }
    return all.length;
  }

  int get pendingCount => _queues.values.fold(0, (sum, queue) => sum + queue.length);
}
