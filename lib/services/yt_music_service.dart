import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track.dart';
import 'local_stream_proxy.dart';

class _CachedStream {
  final String url;
  final DateTime fetchedAt;
  const _CachedStream(this.url, this.fetchedAt);
}

class ResolvedStream {
  final String videoId;
  final String url;
  final AudioOnlyStreamInfo? streamInfo;
  const ResolvedStream({
    required this.videoId,
    required this.url,
    this.streamInfo,
  });
}

class YtMusicService {
  static const String _innerTubeSearchUrl =
      'https://music.youtube.com/youtubei/v1/search?prettyPrint=false';
  static const String _innerTubePlayerUrl =
      'https://www.youtube.com/youtubei/v1/player?prettyPrint=false';
  static const String _visitorIdUrl =
      'https://www.youtube.com/youtubei/v1/visitor_id?prettyPrint=false';

  static const String _visionOsUa =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15';

  static const Map<String, dynamic> _innerTubeContext = {
    'client': {
      'clientName': 'WEB_REMIX',
      'clientVersion': '1.20241127.01.00',
      'hl': 'en',
      'gl': 'IN',
    }
  };

  final Map<String, List<Track>> _searchCache = {};
  final Map<String, _CachedStream> _streamCache = {};
  final YoutubeExplode _yt = YoutubeExplode();
  final LocalStreamProxy _proxy = LocalStreamProxy();

  String? _cachedVisitorData;
  DateTime? _visitorFetchedAt;
  Future<String?>? _visitorFuture;

  void invalidateStreamCache(String videoId) {
    _streamCache.remove(videoId);
  }

  Future<void> warmUpVisitorData() => _getVisitorData();

  Future<List<Track>> searchSongs(String query, {int limit = 20}) async {
    final clean = query.trim();
    if (clean.isEmpty) return [];
    final cacheKey = '${clean.toLowerCase()}::$limit';
    if (_searchCache.containsKey(cacheKey)) {
      return _searchCache[cacheKey]!;
    }

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final resp = await http
            .post(
              Uri.parse(_innerTubeSearchUrl),
              headers: const {
                'Content-Type': 'application/json',
                'User-Agent':
                    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                'Origin': 'https://music.youtube.com',
                'Referer': 'https://music.youtube.com/',
              },
              body: json.encode({
                'context': _innerTubeContext,
                'query': clean,
                'params': 'EgWKAQIIAWoMEAMQBBAJEAoQBRAV',
              }),
            )
            .timeout(const Duration(seconds: 9));

        if (resp.statusCode == 200) {
          final decoded = json.decode(resp.body) as Map<String, dynamic>;
          final parsed = _parseInnerTubeResults(decoded, limit: limit);
          if (parsed.isNotEmpty) {
            _searchCache[cacheKey] = parsed;
            return parsed;
          }
        }
      } catch (_) {}
    }

    try {
      final results = await _yt.search.search(clean);
      final tracks = results.take(limit).map((v) {
        return Track(
          id: 'yt_${v.id.value}',
          videoId: v.id.value,
          title: v.title,
          artist: v.author,
          coverUrl: v.thumbnails.highResUrl,
          durationMs: (v.duration ?? Duration.zero).inMilliseconds,
        );
      }).toList();
      if (tracks.isNotEmpty) _searchCache[cacheKey] = tracks;
      return tracks;
    } catch (_) {
      return [];
    }
  }

  Future<List<ExploreSection>> loadHomeSections() async {
    const queries = [
      ('Top Trending Hits', 'Top Global Music Hits 2025'),
      ('Bollywood Fresh', 'Bollywood Top Hits 2025'),
      ('Chill & Lo-Fi', 'Lofi Chill Beats'),
    ];
    final futures = queries.map((q) async {
      final tracks = await searchSongs(q.$2, limit: 12);
      return ExploreSection(title: q.$1, tracks: tracks);
    });
    final all = await Future.wait(futures);
    return all.where((s) => s.tracks.isNotEmpty).toList();
  }

  Future<String?> _getVisitorData({String? videoId}) async {
    if (_cachedVisitorData != null &&
        _visitorFetchedAt != null &&
        DateTime.now().difference(_visitorFetchedAt!).inMinutes < 45) {
      return _cachedVisitorData;
    }
    if (_visitorFuture != null) return await _visitorFuture;

    final future = _fetchVisitorDataOnce(videoId: videoId);
    _visitorFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_visitorFuture, future)) {
        _visitorFuture = null;
      }
    }
  }

  Future<String?> _fetchVisitorDataOnce({String? videoId}) async {
    try {
      final resp = await http
          .post(
            Uri.parse(_visitorIdUrl),
            headers: const {
              'Content-Type': 'application/json',
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
            },
            body: json.encode({
              'context': {
                'client': {
                  'clientName': 'WEB',
                  'clientVersion': '2.20241127.00.00',
                  'hl': 'en',
                  'gl': 'IN',
                }
              }
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final data = json.decode(utf8.decode(resp.bodyBytes));
        final vd = data['responseContext']?['visitorData']?.toString();
        if (vd != null && vd.isNotEmpty) {
          _cachedVisitorData = vd;
          _visitorFetchedAt = DateTime.now();
          return vd;
        }
      }
    } catch (_) {}

    try {
      final target = 'https://www.youtube.com/watch?v=${videoId ?? '4NRXx6U8ABQ'}';
      final resp = await http.get(
        Uri.parse(target),
        headers: const {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
          'Accept-Language': 'en-US,en;q=0.9',
        },
      ).timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final html = utf8.decode(resp.bodyBytes, allowMalformed: true);
        final match = RegExp(r'"visitorData"\s*:\s*"([^"]+)"').firstMatch(html);
        if (match != null && match.group(1)!.isNotEmpty) {
          _cachedVisitorData = match.group(1)!;
          _visitorFetchedAt = DateTime.now();
          return _cachedVisitorData;
        }
      }
    } catch (_) {}
    return _cachedVisitorData;
  }

  Future<String?> _resolveViaVisionOs(
    String videoId, {
    bool forceRefreshVisitor = false,
  }) async {
    if (forceRefreshVisitor) _cachedVisitorData = null;
    final visitorData = await _getVisitorData(videoId: videoId);
    if (visitorData == null || visitorData.isEmpty) return null;

    try {
      final resp = await http
          .post(
            Uri.parse(_innerTubePlayerUrl),
            headers: {
              'Content-Type': 'application/json',
              'User-Agent': _visionOsUa,
              'X-YouTube-Client-Name': '101',
              'X-YouTube-Client-Version': '1.02',
              'X-Goog-Visitor-Id': visitorData,
            },
            body: json.encode({
              'videoId': videoId,
              'context': {
                'client': {
                  'clientName': 'VISIONOS',
                  'clientVersion': '1.02',
                  'deviceMake': 'Apple',
                  'deviceModel': 'RealityDevice17,1',
                  'userAgent': _visionOsUa,
                  'osName': 'visionOS',
                  'osVersion': '26.5.23O471',
                  'visitorData': visitorData,
                  'hl': 'en',
                  'gl': 'IN',
                }
              }
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (resp.statusCode != 200) return null;
      final data = json.decode(utf8.decode(resp.bodyBytes));
      final status = data['playabilityStatus']?['status']?.toString();
      if (status != 'OK') {
        if (!forceRefreshVisitor) {
          return await _resolveViaVisionOs(videoId, forceRefreshVisitor: true);
        }
        return null;
      }

      final rawFormats =
          (data['streamingData']?['adaptiveFormats'] as List<dynamic>?) ??
              const [];
      final audioFormats = rawFormats
          .whereType<Map<String, dynamic>>()
          .where((f) {
            final mime = f['mimeType']?.toString() ?? '';
            final url = f['url']?.toString() ?? '';
            return mime.startsWith('audio/') && url.startsWith('http');
          })
          .toList();
      if (audioFormats.isEmpty) return null;

      final mp4Formats = audioFormats
          .where((f) => (f['mimeType']?.toString() ?? '').contains('mp4'))
          .toList();
      final pool = mp4Formats.isNotEmpty ? mp4Formats : audioFormats;
      pool.sort((a, b) {
        final ba = (a['bitrate'] as num?)?.toInt() ?? 0;
        final bb = (b['bitrate'] as num?)?.toInt() ?? 0;
        return ba.compareTo(bb);
      });

      final url = pool.last['url'].toString();
      if (await probeStreamUrl(url)) {
        return url;
      }
    } catch (_) {}
    return null;
  }

  Future<ResolvedStream?> resolveAudioStream(Track track) async {
    var vid = track.videoId;
    if (vid == null || vid.isEmpty) {
      final matches =
          await searchSongs('${track.title} ${track.artist}', limit: 1);
      if (matches.isEmpty) return null;
      vid = matches.first.videoId;
    }
    if (vid == null || vid.isEmpty) return null;

    final cached = _streamCache[vid];
    if (cached != null &&
        DateTime.now().difference(cached.fetchedAt) <
            const Duration(hours: 2)) {
      if (await probeStreamUrl(cached.url)) {
        return ResolvedStream(videoId: vid, url: cached.url);
      }
      _streamCache.remove(vid);
    }

    // 1. Primary: VISIONOS InnerTube player + visitorData
    final visionUrl = await _resolveViaVisionOs(vid);
    if (visionUrl != null) {
      _streamCache[vid] = _CachedStream(visionUrl, DateTime.now());
      return ResolvedStream(videoId: vid, url: visionUrl);
    }

    // 2. Fallback: YoutubeExplode multi-client + LocalStreamProxy
    final clientBatches = <List<YoutubeApiClient>>[
      [YoutubeApiClient.ios],
      [YoutubeApiClient.safari, YoutubeApiClient.android],
      [],
    ];

    AudioOnlyStreamInfo? bestStream;
    for (final clients in clientBatches) {
      try {
        final manifest = clients.isEmpty
            ? await _yt.videos.streamsClient
                .getManifest(vid)
                .timeout(const Duration(seconds: 10))
            : await _yt.videos.streamsClient
                .getManifest(vid, ytClients: clients)
                .timeout(const Duration(seconds: 10));

        final audioOnly = manifest.audioOnly.toList();
        if (audioOnly.isEmpty) continue;
        audioOnly.sort((a, b) => b.bitrate.compareTo(a.bitrate));
        final chosen = audioOnly.first;
        bestStream ??= chosen;

        final url = chosen.url.toString();
        if (await probeStreamUrl(url)) {
          _streamCache[vid] = _CachedStream(url, DateTime.now());
          return ResolvedStream(videoId: vid, url: url, streamInfo: chosen);
        }
      } catch (_) {}
    }

    if (bestStream != null) {
      final proxyUri = await _proxy.registerStream(vid, bestStream, _yt);
      return ResolvedStream(
        videoId: vid,
        url: proxyUri.toString(),
        streamInfo: bestStream,
      );
    }
    return null;
  }

  Future<String?> createLocalProxyForVideo(String videoId) async {
    try {
      final manifest = await _yt.videos.streamsClient
          .getManifest(
            videoId,
            ytClients: [YoutubeApiClient.ios, YoutubeApiClient.android],
          )
          .timeout(const Duration(seconds: 10));
      final audioOnly = manifest.audioOnly.toList();
      if (audioOnly.isEmpty) return null;
      audioOnly.sort((a, b) => b.bitrate.compareTo(a.bitrate));
      final proxyUri = await _proxy.registerStream(videoId, audioOnly.first, _yt);
      return proxyUri.toString();
    } catch (_) {
      return null;
    }
  }

  Future<AudioOnlyStreamInfo?> resolveBestDownloadStream(Track track) async {
    var vid = track.videoId;
    if (vid == null || vid.isEmpty) {
      final matches =
          await searchSongs('${track.title} ${track.artist}', limit: 1);
      if (matches.isEmpty) return null;
      vid = matches.first.videoId;
    }
    if (vid == null || vid.isEmpty) return null;

    try {
      final manifest = await _yt.videos.streamsClient
          .getManifest(
            vid,
            ytClients: [YoutubeApiClient.ios, YoutubeApiClient.android],
          )
          .timeout(const Duration(seconds: 12));
      final audioOnly = manifest.audioOnly.toList();
      if (audioOnly.isEmpty) return null;
      audioOnly.sort((a, b) => b.bitrate.compareTo(a.bitrate));
      return audioOnly.first;
    } catch (_) {
      return null;
    }
  }

  /// Fetches uploads from a personal YouTube channel (@handle or channel URL)
  /// or resolves direct/unlisted YouTube video URLs.
  Future<List<Track>> fetchChannelOrUnlisted(String rawInput) async {
    final lines = rawInput
        .split(RegExp(r'[\n,\s]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (lines.isEmpty) return [];

    final tracks = <Track>[];
    for (final entry in lines) {
      try {
        if (entry.startsWith('@') ||
            entry.contains('/@') ||
            entry.contains('/channel/')) {
          final ch = entry.contains('/channel/')
              ? await _yt.channels.get(
                  entry.split('/channel/').last.split('/').first,
                )
              : await _yt.channels.getByHandle(
                  entry.contains('/@')
                      ? '@${entry.split('/@').last.split('/').first}'
                      : entry,
                );
          final uploads =
              await _yt.channels.getUploads(ch.id).take(25).toList();
          for (final v in uploads) {
            tracks.add(
              Track(
                id: 'yt_${v.id.value}',
                videoId: v.id.value,
                title: v.title,
                artist: v.author,
                coverUrl: v.thumbnails.highResUrl,
                durationMs: (v.duration ?? Duration.zero).inMilliseconds,
              ),
            );
          }
        } else {
          final v = await _yt.videos.get(entry);
          tracks.add(
            Track(
              id: 'yt_${v.id.value}',
              videoId: v.id.value,
              title: v.title,
              artist: v.author,
              coverUrl: v.thumbnails.highResUrl,
              durationMs: (v.duration ?? Duration.zero).inMilliseconds,
            ),
          );
        }
      } catch (_) {}
    }
    return tracks;
  }

  List<Track> _parseInnerTubeResults(
    Map<String, dynamic> data, {
    required int limit,
  }) {
    final tracks = <Track>[];
    final items = <Map<String, dynamic>>[];

    void collectRenderers(dynamic node) {
      if (node is Map<String, dynamic>) {
        if (node.containsKey('musicResponsiveListItemRenderer')) {
          final r = node['musicResponsiveListItemRenderer'];
          if (r is Map<String, dynamic>) items.add(r);
          return;
        }
        for (final v in node.values) {
          collectRenderers(v);
        }
      } else if (node is List) {
        for (final v in node) {
          collectRenderers(v);
        }
      }
    }

    collectRenderers(data);

    for (final r in items) {
      if (tracks.length >= limit) break;
      final vid = _extractVideoId(r);
      if (vid == null || vid.isEmpty) continue;

      final flexCols = r['flexColumns'] as List<dynamic>? ?? [];
      final title = _readColText(flexCols, 0);
      final metaRuns = _readColRuns(flexCols, 1);
      if (title.isEmpty) continue;

      var artist = '';
      var durationMs = 0;
      for (final run in metaRuns) {
        final text = run.trim();
        if (text.isEmpty || text == '•' || text == 'Song' || text == 'Video') {
          continue;
        }
        final parsedDur = _parseDuration(text);
        if (parsedDur > 0) {
          durationMs = parsedDur;
        } else if (artist.isEmpty) {
          artist = text;
        }
      }
      if (artist.isEmpty) artist = 'Unknown Artist';

      tracks.add(
        Track(
          id: 'yt_$vid',
          videoId: vid,
          title: title,
          artist: artist,
          coverUrl: 'https://i.ytimg.com/vi/$vid/hqdefault.jpg',
          durationMs: durationMs,
        ),
      );
    }

    return tracks;
  }

  String? _extractVideoId(Map<String, dynamic> renderer) {
    try {
      final overlay = renderer['overlay']?['musicItemThumbnailOverlayRenderer']
          ?['content']?['musicPlayButtonRenderer']?['playNavigationEndpoint']
          ?['watchEndpoint']?['videoId'];
      if (overlay is String && overlay.isNotEmpty) return overlay;

      final pData = renderer['playlistItemData']?['videoId'];
      if (pData is String && pData.isNotEmpty) return pData;

      final nav = renderer['navigationEndpoint']?['watchEndpoint']?['videoId'];
      if (nav is String && nav.isNotEmpty) return nav;
    } catch (_) {}
    return null;
  }

  String _readColText(List<dynamic> cols, int index) {
    return _readColRuns(cols, index).join('').trim();
  }

  List<String> _readColRuns(List<dynamic> cols, int index) {
    if (index >= cols.length) return [];
    final runs = cols[index]?['musicResponsiveListItemFlexColumnRenderer']
        ?['text']?['runs'] as List<dynamic>?;
    if (runs == null) return [];
    return runs
        .whereType<Map<String, dynamic>>()
        .map((e) => e['text']?.toString() ?? '')
        .toList();
  }

  int _parseDuration(String text) {
    final parts = text.split(':');
    if (parts.length < 2 || parts.length > 3) return 0;
    final nums = parts.map(int.tryParse).toList();
    if (nums.any((n) => n == null)) return 0;
    if (nums.length == 2) {
      return ((nums[0]! * 60) + nums[1]!) * 1000;
    }
    return ((nums[0]! * 3600) + (nums[1]! * 60) + nums[2]!) * 1000;
  }

  void dispose() {
    _proxy.dispose();
    _yt.close();
  }
}
