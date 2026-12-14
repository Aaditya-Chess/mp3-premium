import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track.dart';

class ImportedPlaylistResult {
  final String name;
  final List<Track> tracks;
  const ImportedPlaylistResult({required this.name, required this.tracks});
}

class PlaylistImportService {
  final YoutubeExplode _yt = YoutubeExplode();

  Future<ImportedPlaylistResult?> importFromUrl(String rawUrl) async {
    final url = rawUrl.trim();
    if (url.isEmpty) return null;

    if (url.contains('open.spotify.com')) {
      return _importSpotifyUrl(url);
    }
    if (url.contains('youtube.com') ||
        url.contains('youtu.be') ||
        url.contains('list=')) {
      return _importYouTubePlaylist(url);
    }
    return null;
  }

  Future<ImportedPlaylistResult?> _importYouTubePlaylist(String url) async {
    try {
      final uri = Uri.tryParse(url);
      final listId = uri?.queryParameters['list'] ?? url;
      final playlist = await _yt.playlists.get(listId);
      final videos = await _yt.playlists
          .getVideos(playlist.id)
          .take(80)
          .toList();
      if (videos.isEmpty) return null;

      final tracks = videos
          .map(
            (v) => Track(
              id: 'yt_${v.id.value}',
              videoId: v.id.value,
              title: v.title,
              artist: v.author,
              coverUrl: v.thumbnails.highResUrl,
              durationMs: (v.duration ?? Duration.zero).inMilliseconds,
            ),
          )
          .toList();

      return ImportedPlaylistResult(
        name: playlist.title.isNotEmpty ? playlist.title : 'YouTube Playlist',
        tracks: tracks,
      );
    } catch (_) {
      return null;
    }
  }

  Future<ImportedPlaylistResult?> _importSpotifyUrl(String url) async {
    try {
      final clean = url.split('?').first;
      final embedUrl = clean.replaceFirst(
        'open.spotify.com/',
        'open.spotify.com/embed/',
      );
      final resp = await http.get(
        Uri.parse(embedUrl),
        headers: const {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        },
      ).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return null;

      final match = RegExp(
        r'<script id="__NEXT_DATA__" type="application/json">(.*?)</script>',
        dotAll: true,
      ).firstMatch(resp.body);
      if (match == null) return null;

      final decoded = json.decode(match.group(1)!) as Map<String, dynamic>;
      final entity = decoded['props']?['pageProps']?['state']?['data']
          ?['entity'] as Map<String, dynamic>?;
      if (entity == null) return null;

      final title = entity['title']?.toString() ??
          entity['name']?.toString() ??
          'Spotify Import';
      final rawList = (entity['trackList'] as List<dynamic>?) ?? const [];
      final tracks = <Track>[];

      for (final item in rawList) {
        if (item is! Map<String, dynamic>) continue;
        final tTitle = item['title']?.toString() ?? '';
        final tArtist = item['subtitle']?.toString() ?? 'Unknown Artist';
        final uriStr = item['uri']?.toString() ?? '';
        final durMs = (item['duration'] as num?)?.toInt() ?? 0;
        if (tTitle.isEmpty) continue;
        final spId = uriStr.isNotEmpty
            ? 'sp_${uriStr.split(':').last}'
            : 'sp_${tTitle.hashCode}';
        tracks.add(
          Track(
            id: spId,
            title: tTitle,
            artist: tArtist,
            durationMs: durMs,
          ),
        );
      }

      if (tracks.isEmpty && entity['type'] == 'track') {
        final tTitle = entity['name']?.toString() ?? title;
        final artists = (entity['artists'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((a) => a['name']?.toString() ?? '')
            .where((n) => n.isNotEmpty)
            .join(', ');
        tracks.add(
          Track(
            id: 'sp_${tTitle.hashCode}',
            title: tTitle,
            artist: artists.isNotEmpty ? artists : 'Unknown Artist',
          ),
        );
      }

      if (tracks.isEmpty) return null;
      return ImportedPlaylistResult(name: title, tracks: tracks);
    } catch (_) {
      return null;
    }
  }

  void dispose() => _yt.close();
}
