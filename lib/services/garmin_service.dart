import 'dart:async';
import 'package:watch_connectivity_garmin/watch_connectivity_garmin.dart';

/// Manages two-way communication with the Garmin watch app via Garmin Connect Mobile.
///
/// Phone → Watch : [sendStartSession] — tells the watch to begin logging
/// Watch → Phone : listen to [batchStream] — receives committed batches
class GarminService {
  // Must match the id in manifest.xml
  static const _appId = 'a3c4e2f1-8b7d-4c9a-b1e3-d2f5a8c9b0e4';

  final _watch = WatchConnectivityGarmin();
  final _batchController =
      StreamController<Map<String, dynamic>>.broadcast();

  bool _initialized = false;

  /// Stream of batch maps received from the watch.
  /// Each map has keys: 'makes' (int) and 'throws' (int).
  Stream<Map<String, dynamic>> get batchStream => _batchController.stream;

  Future<void> initialize() async {
    try {
      await _watch.initialize(const GarminInitializationOptions(
        applicationId: _appId,
        urlScheme: 'putttracker', // iOS only – required field
      ));
      _watch.messageStream.listen(_onWatchMessage);
      _initialized = true;
    } catch (_) {
      // Garmin Connect Mobile not installed or SDK error – degrade gracefully
    }
  }

  void _onWatchMessage(Map<String, dynamic> msg) {
    if (msg['type'] == 'batch') {
      _batchController.add({
        'makes': (msg['makes'] as num).toInt(),
        'throws': (msg['throws'] as num).toInt(),
      });
    }
  }

  /// Tells the watch app to start a session (moves it from WaitView → MakesView).
  Future<void> sendStartSession({required int batchSize}) async {
    if (!_initialized) return;
    try {
      await _watch.sendMessage({
        'type': 'start_session',
        'batchSize': batchSize,
      });
    } catch (_) {}
  }

  Future<void> sendBatchSizeUpdate({required int batchSize}) async {
    if (!_initialized) return;
    try {
      await _watch.sendMessage({
        'type': 'sync_batch_size',
        'batchSize': batchSize,
      });
    } catch (_) {}
  }

  void dispose() {
    _batchController.close();
  }
}
