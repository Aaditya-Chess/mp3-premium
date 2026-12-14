import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/playlist.dart';
import '../models/track.dart';
import '../services/local_storage_service.dart';
import '../services/playlist_import_service.dart';
import '../services/yt_music_service.dart';

class LibraryProvider extends ChangeNotifier {
  final LocalStorageService storage;
  final YtMusicService ytMusic;

  Map<String, Track> _tracks = {};
  List<String> _likedIds = [];
  List<UserPlaylist> _playlists = [];
  List<String> _recentTrackIds = [];
  List<ExploreSection> _homeSections = [];
  bool _homeLoading = false;

  final Set<String> _activeDownloads = {};
  final Map<String, double> _downloadProgress = {};

  LibraryProvider({
    required this.storage,
    required this.ytMusic,
  });

  List<Track> get likedTracks => _likedIds
      .map((id) => _tracks[id])
      .whereType<Track>()
      .toList();

  List<Track> get downloadedTracks => _tracks.values
      .where((t) => t.isDownloaded)
      .toList();

  List<Track> get recentTracks => _recentTrackIds
      .map((id) => _tracks[id])
      .whereType<Track>()
      .toList();

  List<UserPlaylist> get playlists => List.unmodifiable(_playlists);
  List<ExploreSection> get homeSections => _homeSections;
  bool get homeLoading => _homeLoading;
  List<String> get recentSearches => storage.recentSearches;

  Track? getTrackById(String id) => _tracks[id];
  bool isLiked(String id) => _likedIds.contains(id);
  double? downloadProgressFor(String id) => _downloadProgress[id];
  bool isDownloading(String id) => _activeDownloads.contains(id);

  Future<void> load() async {
    final snap = await storage.loadLibrary();
    _tracks = Map<String, Track>.from(snap.tracks);
    _likedIds = List<String>.from(snap.likedIds);
    _playlists = List<UserPlaylist>.from(snap.playlists);
    _recentTrackIds = List<String>.from(snap.recentTrackIds);
    notifyListeners();
  }

  Future<void> _persist() async {
    await storage.saveLibrary(
      LibrarySnapshot(
        tracks: _tracks,
        likedIds: _likedIds,
        playlists: _playlists,
        recentTrackIds: _recentTrackIds,
      ),
    );
  }

  Future<void> loadHomeSections({bool forceRefresh = false}) async {
    if (_homeLoading) return;
    if (!forceRefresh && _homeSections.isNotEmpty) return;
    _homeLoading = true;
    notifyListeners();
    try {
      _homeSections = await ytMusic.loadHomeSections();
    } finally {
      _homeLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleLike(Track track) async {
    _tracks[track.id] = _tracks[track.id] ?? track;
    if (_likedIds.contains(track.id)) {
      _likedIds.remove(track.id);
    } else {
      _likedIds.insert(0, track.id);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> recordPlay(Track track) async {
    _tracks[track.id] = _tracks[track.id] ?? track;
    _recentTrackIds.remove(track.id);
    _recentTrackIds.insert(0, track.id);
    if (_recentTrackIds.length > 20) {
      _recentTrackIds.removeRange(20, _recentTrackIds.length);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> addSearchHistory(String q) async {
    await storage.addRecentSearch(q);
    notifyListeners();
  }

  Future<void> clearSearchHistory() async {
    await storage.clearRecentSearches();
    notifyListeners();
  }

  Future<void> createPlaylist(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    _playlists.insert(
      0,
      UserPlaylist(
        id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
        name: clean,
        trackIds: const [],
      ),
    );
    await _persist();
    notifyListeners();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists.removeWhere((p) => p.id == playlistId);
    await _persist();
    notifyListeners();
  }

  Future<UserPlaylist?> importPlaylistFromUrl(String url) async {
    final svc = PlaylistImportService();
    try {
      final res = await svc.importFromUrl(url);
      if (res == null || res.tracks.isEmpty) return null;
      for (final t in res.tracks) {
        _tracks[t.id] = _tracks[t.id] ?? t;
      }
      final cover = res.tracks
          .map((t) => t.coverUrl)
          .firstWhere((c) => c.isNotEmpty, orElse: () => '');
      final pl = UserPlaylist(
        id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
        name: res.name,
        trackIds: res.tracks.map((t) => t.id).toList(),
        coverUrl: cover.isNotEmpty ? cover : null,
      );
      _playlists.insert(0, pl);
      await _persist();
      notifyListeners();
      return pl;
    } finally {
      svc.dispose();
    }
  }

  Future<void> addTrackToPlaylist(String playlistId, Track track) async {
    _tracks[track.id] = _tracks[track.id] ?? track;
    _playlists = _playlists.map((p) {
      if (p.id != playlistId) return p;
      if (p.trackIds.contains(track.id)) return p;
      return p.copyWith(
        trackIds: [...p.trackIds, track.id],
        coverUrl: p.coverUrl ?? (track.coverUrl.isNotEmpty ? track.coverUrl : null),
      );
    }).toList();
    await _persist();
    notifyListeners();
  }

  List<Track> getPlaylistTracks(UserPlaylist pl) =>
      pl.trackIds.map((id) => _tracks[id]).whereType<Track>().toList();

  Future<bool> downloadTrackOffline(Track track) async {
    if (_activeDownloads.contains(track.id)) return false;
    _activeDownloads.add(track.id);
    _downloadProgress[track.id] = 0.05;
    notifyListeners();

    try {
      final streamInfo = await ytMusic.resolveBestDownloadStream(track);
      if (streamInfo == null) return false;

      final safeId = track.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final ext = streamInfo.container.name == 'mp4' ? 'm4a' : 'webm';
      final file = File('${storage.musicDir.path}/$safeId.$ext');

      final req = http.Request('GET', streamInfo.url);
      req.headers['User-Agent'] =
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36';
      final streamed = await req.send().timeout(const Duration(seconds: 30));
      final total = streamed.contentLength ?? streamInfo.size.totalBytes;

      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          _downloadProgress[track.id] = (received / total).clamp(0.05, 0.99);
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();

      _tracks[track.id] = (_tracks[track.id] ?? track).copyWith(
        localAudioPath: file.path,
      );
      await _persist();
      return true;
    } catch (_) {
      return false;
    } finally {
      _activeDownloads.remove(track.id);
      _downloadProgress.remove(track.id);
      notifyListeners();
    }
  }

  Future<void> deleteDownload(Track track) async {
    await storage.deleteTrackAudio(track);
    if (_tracks.containsKey(track.id)) {
      _tracks[track.id] = _tracks[track.id]!.copyWith(clearLocalAudio: true);
      await _persist();
    }
    notifyListeners();
  }
}
