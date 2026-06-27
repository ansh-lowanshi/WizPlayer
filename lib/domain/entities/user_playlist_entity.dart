class UserPlaylistEntity {
  final String id;
  final String name;
  final DateTime createdAt;
  final List<String> songIds;

  const UserPlaylistEntity({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.songIds,
  });

  UserPlaylistEntity copyWith({
    String? name,
    List<String>? songIds,
  }) {
    return UserPlaylistEntity(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
      songIds: songIds ?? this.songIds,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'songIds': songIds,
      };

  factory UserPlaylistEntity.fromMap(Map<String, dynamic> map) =>
      UserPlaylistEntity(
        id: map['id'] as String,
        name: map['name'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
        songIds: List<String>.from(map['songIds'] as List),
      );
}
