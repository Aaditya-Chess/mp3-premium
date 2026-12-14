class UserPlaylist {
  final String id;
  final String name;
  final List<String> trackIds;
  final String? coverUrl;

  const UserPlaylist({
    required this.id,
    required this.name,
    required this.trackIds,
    this.coverUrl,
  });

  UserPlaylist copyWith({
    String? name,
    List<String>? trackIds,
    String? coverUrl,
  }) {
    return UserPlaylist(
      id: id,
      name: name ?? this.name,
      trackIds: trackIds ?? this.trackIds,
      coverUrl: coverUrl ?? this.coverUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'trackIds': trackIds,
        'coverUrl': coverUrl,
      };

  factory UserPlaylist.fromJson(Map<String, dynamic> json) => UserPlaylist(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'Playlist',
        trackIds: (json['trackIds'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        coverUrl: json['coverUrl']?.toString(),
      );
}
