import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class OfflineQueueService {
  OfflineQueueService({
    FlutterSecureStorage? storage,
    Connectivity? connectivity,
    Future<void> Function(Map<String, dynamic> scan)? onSyncScan,
    void Function(int remainingCount)? onFlushComplete,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _connectivity = connectivity ?? Connectivity(),
        _onSyncScan = onSyncScan,
        _onFlushComplete = onFlushComplete;

  final FlutterSecureStorage _storage;
  final Connectivity _connectivity;
  Future<void> Function(Map<String, dynamic> scan)? _onSyncScan;
  void Function(int remainingCount)? _onFlushComplete;

  static const String _queueKey = 'edusync_offline_attendance_queue';
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _isFlushing = false;

  /// Attach the callback that sends one scan to Damia's AttendanceService.
  void setSyncHandler(
      Future<void> Function(Map<String, dynamic> scan) handler) {
    _onSyncScan = handler;
  }

  /// Attach a callback notified after [flushQueue] updates encrypted storage.
  void setFlushCompleteHandler(void Function(int remainingCount) handler) {
    _onFlushComplete = handler;
  }

  /// Listen for internet changes and auto-flush within < 5s when online.
  void startNetworkListener() {
    _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        final hasInternet = results.contains(ConnectivityResult.mobile) ||
            results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.ethernet);
        if (hasInternet) {
          flushQueue();
        }
      },
    );
  }

  /// Save a scan securely in encrypted storage when offline.
  Future<void> enqueueScan({
    required String action,
    required String qrToken,
    required double lat,
    required double lng,
    required String scannedAt,
    String? userId,
  }) async {
    final queue = await _readQueue();
    queue.add({
      'action': action,
      'qrToken': qrToken,
      'lat': lat,
      'lng': lng,
      'scannedAt': scannedAt,
      if (userId != null) 'userId': userId,
    });
    await _storage.write(key: _queueKey, value: jsonEncode(queue));
  }

  /// Returns how many offline scans are waiting to sync (for the UI badge).
  Future<int> getPendingCount() async {
    final queue = await _readQueue();
    return queue.length;
  }

  /// Flushes queued scans to the server; keeps failed items safely in storage.
  Future<void> flushQueue() async {
    if (_isFlushing || _onSyncScan == null) return;
    _isFlushing = true;

    try {
      final queue = await _readQueue();
      if (queue.isEmpty) return;

      final remaining = <Map<String, dynamic>>[];

      for (final scan in queue) {
        try {
          await _onSyncScan!(scan);
        } catch (_) {
          // Keep unsent items in storage so nothing is lost if signal drops mid-sync
          remaining.add(scan);
        }
      }

      if (remaining.isEmpty) {
        await _storage.delete(key: _queueKey);
      } else {
        await _storage.write(key: _queueKey, value: jsonEncode(remaining));
      }
      _onFlushComplete?.call(remaining.length);
    } finally {
      _isFlushing = false;
    }
  }

  Future<List> _readQueue() async {
    final existingData = await _storage.read(key: _queueKey);
    if (existingData == null || existingData.isEmpty) return [];
    final decoded = jsonDecode(existingData) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  void dispose() {
    _connectivitySub?.cancel();
  }
}
