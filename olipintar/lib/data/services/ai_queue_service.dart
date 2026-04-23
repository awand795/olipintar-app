import 'dart:async';
import 'dart:collection';

class AIQueueService {
  static final AIQueueService _instance = AIQueueService._internal();
  factory AIQueueService() => _instance;
  AIQueueService._internal();

  final Queue<_AIRequest> _queue = Queue();
  bool _isProcessing = false;
  DateTime? _lastRequestTime;
  final Duration _rateLimit = const Duration(seconds: 41); // Aman di 41 detik

  // Stream untuk memberi tahu UI status antrean
  final _statusController = StreamController<String>.broadcast();
  Stream<String> get statusStream => _statusController.stream;

  Future<T> enqueue<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _queue.add(_AIRequest(task, completer));
    _processQueue();
    return completer.future;
  }

  void _processQueue() async {
    if (_isProcessing || _queue.isEmpty) return;
    _isProcessing = true;

    while (_queue.isNotEmpty) {
      final request = _queue.first;
      
      // Cek apakah harus menunggu rate limit
      if (_lastRequestTime != null) {
        final elapsed = DateTime.now().difference(_lastRequestTime!);
        if (elapsed < _rateLimit) {
          final waitTime = _rateLimit - elapsed;
          for (int i = waitTime.inSeconds; i > 0; i--) {
            _statusController.add("Mengantre... Tunggu $i detik (Rate Limit)");
            await Future.delayed(const Duration(seconds: 1));
          }
        }
      }

      _statusController.add("Sedang Memproses...");
      try {
        final result = await request.task();
        _lastRequestTime = DateTime.now();
        request.completer.complete(result);
      } catch (e) {
        request.completer.completeError(e);
      } finally {
        _queue.removeFirst();
      }
    }

    _isProcessing = false;
    _statusController.add(""); // Reset status
  }
}

class _AIRequest {
  final Future Function() task;
  final Completer completer;
  _AIRequest(this.task, this.completer);
}
