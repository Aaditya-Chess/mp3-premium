class Track {
  final String id;
  final String? videoId;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final int durationMs;
  final String? localAudioPath;

  const Track({
    required this.id,
    this.videoId,
    required this.title,
    required this.artist,
    this.album = '',
    this.coverUrl = '',
    this.durationMs = 0,
    this.localAudioPath,
  });

  bool get isDownloaded =>
      localAudioPath != null && localAudioPath!.isNotEmpty;

  String get formattedDuration {
    final totalSec = durationMs ~/ 1000;
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Track copyWith({
    String? videoId,
    String? title,
    String? artist,
    String? album,
    String? coverUrl,
    int? durationMs,
    String? localAudioPath,
    bool clearLocalAudio = false,
  }) {
    return Track(
      id: id,
      videoId: videoId ?? this.videoId,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      coverUrl: coverUrl ?? this.coverUrl,
      durationMs: durationMs ?? this.durationMs,
      localAudioPath:
          clearLocalAudio ? null : (localAudioPath ?? this.localAudioPath),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'videoId': videoId,
        'title': title,
        'artist': artist,
        'album': album,
        'coverUrl': coverUrl,
        'durationMs': durationMs,
        'localAudioPath': localAudioPath,
      };

  factory Track.fromJson(Map<String, dynamic> json) => Track(
        id: json['id']?.toString() ?? '',
        videoId: json['videoId']?.toString(),
        title: json['title']?.toString() ?? 'Unknown Track',
        artist: json['artist']?.toString() ?? 'Unknown Artist',
        album: json['album']?.toString() ?? '',
        coverUrl: json['coverUrl']?.toString() ?? '',
        durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
        localAudioPath: json['localAudioPath']?.toString(),
      );
}

class ExploreSection {
  final String title;
  final List<Track> tracks;

  const ExploreSection({
    required this.title,
    required this.tracks,
  });
}
