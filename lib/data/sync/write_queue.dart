import 'dart:collection';

final class SpendingWriteQueue {
  final Queue<Future<void> Function()> _ops = Queue();
  bool _busy = false;

  void enqueue(Future<void> Function() task) {
    _ops.addLast(task);
    _drain();
  }

  Future<void> _drain() async {
    if (_busy) return;
    _busy = true;
    try {
      while (_ops.isNotEmpty) {
        final op = _ops.removeFirst();
        await op();
      }
    } finally {
      _busy = false;
      if (_ops.isNotEmpty) {
        await _drain();
      }
    }
  }

  Future<void> clearForTest() async {
    _ops.clear();
  }
}
