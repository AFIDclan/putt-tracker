import 'package:flutter/foundation.dart';
import '../db/database.dart';
import '../models/session.dart';
import '../models/batch.dart';

class SessionProvider extends ChangeNotifier {
  final _db = DatabaseHelper();

  List<Session> _sessions = [];
  List<Session> get sessions => _sessions;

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
    notifyListeners();
  }

  void incrementMake() {
    if (_currentBatchMakes < _batchSize) {
      _currentBatchMakes++;
      notifyListeners();
    }
  }

  void decrementMake() {
    if (_currentBatchMakes > 0) {
      _currentBatchMakes--;
      notifyListeners();
    }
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
    _sessionActive = false;
    _activeBatches = [];
    _currentBatchMakes = 0;
    _photoPath = null;
    await load();
  }

  void cancelSession() {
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
