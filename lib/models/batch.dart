class Batch {
  final int? id;
  final int sessionId;
  final double distance;
  final int throws;
  final int makes;
  final DateTime createdAt;

  const Batch({
    this.id,
    required this.sessionId,
    required this.distance,
    required this.throws,
    required this.makes,
    required this.createdAt,
  });

  double get makePercentage =>
      throws == 0 ? 0.0 : makes / throws * 100;

  Map<String, dynamic> toMap() => {
        'id': id,
        'session_id': sessionId,
        'distance': distance,
        'throws': throws,
        'makes': makes,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Batch.fromMap(Map<String, dynamic> map) => Batch(
        id: map['id'] as int,
        sessionId: map['session_id'] as int,
        distance: (map['distance'] as num).toDouble(),
        throws: map['throws'] as int,
        makes: map['makes'] as int,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      );
}
