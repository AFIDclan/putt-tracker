import 'batch.dart';

class Session {
  final int? id;
  final DateTime date;
  final int? basketId;
  final String? basketName;
  final int? windLevel;
  final String? notes;
  final bool isComplete;
  final List<Batch> batches;
  final String? photoPath;

  const Session({
    this.id,
    required this.date,
    this.basketId,
    this.basketName,
    this.windLevel,
    this.notes,
    this.isComplete = false,
    this.batches = const [],
    this.photoPath,
  });

  int get totalThrows => batches.fold(0, (s, b) => s + b.throws);
  int get totalMakes => batches.fold(0, (s, b) => s + b.makes);
  double get makePercentage =>
      totalThrows == 0 ? 0.0 : totalMakes / totalThrows * 100;

  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date.millisecondsSinceEpoch,
        'basket_id': basketId,
        'wind_level': windLevel,
        'notes': notes,
        'is_complete': isComplete ? 1 : 0,
        'created_at': date.millisecondsSinceEpoch,
        'photo_path': photoPath,
      };

  factory Session.fromMap(
    Map<String, dynamic> map, {
    List<Batch> batches = const [],
  }) =>
      Session(
        id: map['id'] as int,
        date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
        basketId: map['basket_id'] as int?,
        basketName: map['basket_name'] as String?,
        windLevel: map['wind_level'] as int?,
        notes: map['notes'] as String?,
        isComplete: (map['is_complete'] as int) == 1,
        batches: batches,
        photoPath: map['photo_path'] as String?,
      );

  Session copyWith({
    int? id,
    int? basketId,
    String? basketName,
    int? windLevel,
    String? notes,
    bool? isComplete,
    List<Batch>? batches,
    String? photoPath,
  }) =>
      Session(
        id: id ?? this.id,
        date: date,
        basketId: basketId ?? this.basketId,
        basketName: basketName ?? this.basketName,
        windLevel: windLevel ?? this.windLevel,
        notes: notes ?? this.notes,
        isComplete: isComplete ?? this.isComplete,
        batches: batches ?? this.batches,
        photoPath: photoPath ?? this.photoPath,
      );
}
