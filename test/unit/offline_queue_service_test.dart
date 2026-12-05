import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:edusync/services/offline_queue_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeConnectivity extends Fake implements Connectivity {
  final StreamController<List<ConnectivityResult>> _controller =
      StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;

  void emit(List<ConnectivityResult> results) => _controller.add(results);

  Future<void> close() => _controller.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeConnectivity fakeConnectivity;
  late OfflineQueueService queueService;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    fakeConnectivity = _FakeConnectivity();
    queueService = OfflineQueueService(
      storage: const FlutterSecureStorage(),
      connectivity: fakeConnectivity,
    );
  });

  tearDown(() async {
    queueService.dispose();
    await fakeConnectivity.close();
  });

  group('OfflineQueueService (NFR-06)', () {
    test('starts with 0 pending scans when storage is empty', () async {
      expect(await queueService.getPendingCount(), 0);
    });

    test('enqueueScan saves a scan and increments pending count', () async {
      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-001',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );

      expect(await queueService.getPendingCount(), 1);
    });

    test('enqueueScan preserves multiple scans in order with optional userId',
        () async {
      final synced = <Map<String, dynamic>>[];
      queueService.setSyncHandler((scan) async => synced.add(scan));

      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-FIRST',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
        userId: 'user-1',
      );
      await queueService.enqueueScan(
        action: 'check_out',
        qrToken: 'QR-SECOND',
        lat: 1.46,
        lng: 110.34,
        scannedAt: '2026-12-05T13:00:00.000Z',
      );

      expect(await queueService.getPendingCount(), 2);
      await queueService.flushQueue();

      expect(synced.length, 2);
      expect(synced[0]['qrToken'], 'QR-FIRST');
      expect(synced[0]['userId'], 'user-1');
      expect(synced[1]['qrToken'], 'QR-SECOND');
      expect(synced[1].containsKey('userId'), isFalse);
    });

    test('flushQueue sends all queued scans and clears storage', () async {
      final syncedTokens = <String>[];
      queueService.setSyncHandler((scan) async {
        syncedTokens.add(scan['qrToken'] as String);
      });

      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-101',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );

      await queueService.flushQueue();

      expect(syncedTokens, ['QR-101']);
      expect(await queueService.getPendingCount(), 0);
    });

    test('flushQueue does nothing safely when no sync handler is attached',
        () async {
      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-NO-HANDLER',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );

      await queueService.flushQueue();

      expect(await queueService.getPendingCount(), 1);
    });

    test('flushQueue keeps failed scans safely while clearing succeeded ones',
        () async {
      queueService.setSyncHandler((scan) async {
        if (scan['qrToken'] == 'QR-FAIL') {
          throw Exception('Temporary network timeout');
        }
      });

      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-OK',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );
      await queueService.enqueueScan(
        action: 'check_out',
        qrToken: 'QR-FAIL',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T13:05:00.000Z',
      );

      await queueService.flushQueue();

      expect(await queueService.getPendingCount(), 1);
    });

    test('flushQueue prevents concurrent duplicate flushes', () async {
      final completer = Completer<void>();
      var callCount = 0;

      queueService.setSyncHandler((scan) async {
        callCount++;
        await completer.future;
      });

      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-CONCURRENT',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );

      final firstFlush = queueService.flushQueue();
      final secondFlush = queueService.flushQueue();
      completer.complete();
      await Future.wait([firstFlush, secondFlush]);

      expect(callCount, 1);
      expect(await queueService.getPendingCount(), 0);
    });

    test('constructor accepts onSyncScan callback directly', () async {
      final received = <String>[];
      final customQueue = OfflineQueueService(
        storage: const FlutterSecureStorage(),
        connectivity: fakeConnectivity,
        onSyncScan: (scan) async => received.add(scan['action'] as String),
      );

      await customQueue.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-CTOR',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );
      await customQueue.flushQueue();

      expect(received, ['check_in']);
      customQueue.dispose();
    });

    test('startNetworkListener auto-flushes when Wi-Fi or mobile returns',
        () async {
      final synced = <String>[];
      queueService.setSyncHandler((scan) async {
        synced.add(scan['qrToken'] as String);
      });
      queueService.startNetworkListener();

      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-WIFI',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );

      fakeConnectivity.emit([ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(synced, ['QR-WIFI']);
      expect(await queueService.getPendingCount(), 0);
    });

    test('startNetworkListener ignores offline events and stops after dispose',
        () async {
      var syncCalls = 0;
      queueService.setSyncHandler((_) async => syncCalls++);
      queueService.startNetworkListener();

      await queueService.enqueueScan(
        action: 'check_in',
        qrToken: 'QR-STILL-OFFLINE',
        lat: 1.45,
        lng: 110.33,
        scannedAt: '2026-12-05T06:45:00.000Z',
      );

      fakeConnectivity.emit([ConnectivityResult.none]);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(syncCalls, 0);

      queueService.dispose();
      fakeConnectivity.emit([ConnectivityResult.mobile]);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(syncCalls, 0);
    });
  });
}
