class Basket {
  final int? id;
  final String name;
  final DateTime createdAt;
  final String? imagePath;

  const Basket({
    this.id,
    required this.name,
    required this.createdAt,
    this.imagePath,
  });

  double get makePercentage => 0.0; // placeholder for compatibility

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'created_at': createdAt.millisecondsSinceEpoch,
        'image_path': imagePath,
      };

  factory Basket.fromMap(Map<String, dynamic> map) => Basket(
        id: map['id'] as int,
        name: map['name'] as String,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        imagePath: map['image_path'] as String?,
      );

  Basket copyWith({int? id, String? name, Object? imagePath = _sentinel}) =>
      Basket(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt,
        imagePath:
            imagePath == _sentinel ? this.imagePath : imagePath as String?,
      );
}

const _sentinel = Object();
