import 'dart:async';
import 'package:flutter/foundation.dart';
import '../db/database.dart';
import '../models/session.dart';
import '../models/batch.dart';
import '../services/garmin_service.dart';

class SessionProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  final GarminService? _garmin;
  StreamSubscription<Map<String, dynamic>>? _watchSub;

  SessionProvider({GarminService? garminService}) : _garmin = garminService;

  List<Session> _sessions = [];
  List<Session> get sessions => _sessions;

  Session? getSessionById(int id) {
    for (final session in _sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  // ── Active session state ─────────────────────────────────────────────────

  List<Batch> _activeBatches = [];
  double _currentDistance = 30.0;
  int _batchSize = 4;
  int _currentBatchMakes = 0;
  bool _sessionActive = false;
  String? _photoPath;

  List<Batch> get activeBatches => _activeBatches;
  double get currentDistance => _currentDistance;
  int get batchSize => _batchSize;
  int get currentBatchMakes => _currentBatchMakes;
  bool get sessionActive => _sessionActive;
  String? get photoPath => _photoPath;

  int get totalThrows => _activeBatches.fold(0, (s, b) => s + b.throws);
  int get totalMakes => _activeBatches.fold(0, (s, b) => s + b.makes);
  double get makePercentage =>
      totalThrows == 0 ? 0.0 : totalMakes / totalThrows * 100;

  // ── Persistence ──────────────────────────────────────────────────────────

  Future<void> load() async {
    _sessions = await _db.getSessions();
    notifyListeners();
  }

  // ── Session lifecycle ────────────────────────────────────────────────────

  void startSession() {
    _activeBatches = [];
    _currentDistance = 30.0;
    _batchSize = 4;
    _currentBatchMakes = 0;
    _sessionActive = true;
    _photoPath = null;
    // Tell the watch to start logging
    _garmin?.sendStartSession(batchSize: _batchSize);
    // Listen for batches submitted from the watch
    _watchSub?.cancel();
    _watchSub = _garmin?.batchStream.listen((msg) {
      addWatchBatch(
        msg['makes'] as int,
        msg['throws'] as int,
      );
    });
    notifyListeners();
  }

  /// Called when a batch is submitted from the Garmin watch.
  void addWatchBatch(int makes, int throws) {
    if (!_sessionActive) return;
    _activeBatches = [
      ..._activeBatches,
      Batch(
        sessionId: 0,
        distance: _currentDistance,
        throws: throws,
        makes: makes,
        createdAt: DateTime.now(),
      ),
    ];
    notifyListeners();
  }

  void setDistance(double d) {
    _currentDistance = d;
    notifyListeners();
  }

  void setPhotoPath(String? path) {
    _photoPath = path;
    notifyListeners();
  }

  void setBatchSize(int s) {
    _batchSize = s;
    // Clamp current makes to new batch size
    if (_currentBatchMakes > s) _currentBatchMakes = s;
    if (_sessionActive) {
      _garmin?.sendBatchSizeUpdate(batchSize: s);
    }
    notifyListeners();
  }

  void incrementMake() {
    if (_currentBatchMakes < _batchSize) {
      _currentBatchMakes++;
      notifyListeners();
    }
  }

  void decrementMake() {
    // Wrap: 0 → batchSize so hitting − a few times from full is quick
    _currentBatchMakes =
        _currentBatchMakes > 0 ? _currentBatchMakes - 1 : _batchSize;
    notifyListeners();
  }

  void logBatch() {
    _activeBatches = [
      ..._activeBatches,
      Batch(
        sessionId: 0,
        distance: _currentDistance,
        throws: _batchSize,
        makes: _currentBatchMakes,
        createdAt: DateTime.now(),
      ),
    ];
    _currentBatchMakes = 0;
    notifyListeners();
  }

  void removeActiveBatchAt(int index) {
    if (index < 0 || index >= _activeBatches.length) return;
    _activeBatches = [..._activeBatches]..removeAt(index);
    notifyListeners();
  }

  Future<void> saveSession({
    int? basketId,
    String? basketName,
    int? windLevel,
    String? notes,
    String? photoPath,
  }) async {
    final now = DateTime.now();
    final session = Session(
      date: now,
      basketId: basketId,
      basketName: basketName,
      windLevel: windLevel,
      notes: notes,
      isComplete: true,
      batches: _activeBatches,
      photoPath: photoPath ?? _photoPath,
    );
    final sessionId = await _db.insertSession(session);
    for (final b in _activeBatches) {
      await _db.insertBatch(Batch(
        sessionId: sessionId,
        distance: b.distance,
        throws: b.throws,
        makes: b.makes,
        createdAt: b.createdAt,
      ));
    }
    _watchSub?.cancel();
    _watchSub = null;
    _sessionActive = false;
    _activeBatches = [];
    _currentBatchMakes = 0;
    _photoPath = null;
    await load();
  }

  Future<bool> deleteSavedBatch({
    required int sessionId,
    required int batchId,
  }) async {
    await _db.deleteBatch(batchId);
    final remaining = await _db.getBatchesForSession(sessionId);
    if (remaining.isEmpty) {
      await _db.deleteSession(sessionId);
      await load();
      return false;
    }
    await load();
    return true;
  }

  Future<void> updateSavedSession(Session session) async {
    await _db.updateSession(session);
    await load();
  }

  void cancelSession() {
    _watchSub?.cancel();
    _watchSub = null;
    _sessionActive = false;
    _activeBatches = [];
    _currentBatchMakes = 0;
    notifyListeners();
  }

  Future<void> deleteSession(int id) async {
    await _db.deleteSession(id);
    _sessions = _sessions.where((s) => s.id != id).toList();
    notifyListeners();
  }
}
