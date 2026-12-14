import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/playlist.dart';
import '../models/track.dart';

class LibrarySnapshot {
  final Map<String, Track> tracks;
  final List<String> likedIds;
  final List<UserPlaylist> playlists;
  final List<String> recentTrackIds;

  const LibrarySnapshot({
    required this.tracks,
    required this.likedIds,
    required this.playlists,
    required this.recentTrackIds,
  });
}

/// 100% local on-device storage — no backend, no telemetry, no accounts.
class LocalStorageService {
  static const String _keyRecentSearches = 'mp3p_recent_searches';

  late SharedPreferences _prefs;
  late Directory _docsDir;
  late Directory musicDir;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _docsDir = await getApplicationDocumentsDirectory();
    musicDir = Directory('${_docsDir.path}/music');
    if (!musicDir.existsSync()) {
      await musicDir.create(recursive: true);
    }
    _initialized = true;
  }

  List<String> get recentSearches =>
      _prefs.getStringList(_keyRecentSearches) ?? const [];

  Future<void> addRecentSearch(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return;
    final list = List<String>.from(recentSearches);
    list.removeWhere((e) => e.toLowerCase() == clean.toLowerCase());
    list.insert(0, clean);
    if (list.length > 10) list.removeRange(10, list.length);
    await _prefs.setStringList(_keyRecentSearches, list);
  }

  Future<void> clearRecentSearches() async {
    await _prefs.remove(_keyRecentSearches);
  }

  File get _libraryFile => File('${_docsDir.path}/mp3_premium_library.json');

  Future<LibrarySnapshot> loadLibrary() async {
    try {
      if (await _libraryFile.exists()) {
        final raw = await _libraryFile.readAsString();
        final data = json.decode(raw) as Map<String, dynamic>;
        final tracksMap = <String, Track>{};
        final rawTracks = data['tracks'] as Map<String, dynamic>? ?? {};
        rawTracks.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            var t = Track.fromJson(v);
            if (t.localAudioPath != null &&
                !File(t.localAudioPath!).existsSync()) {
              t = t.copyWith(clearLocalAudio: true);
            }
            tracksMap[k] = t;
          }
        });
        return LibrarySnapshot(
          tracks: tracksMap,
          likedIds: (data['likedIds'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList(),
          playlists: (data['playlists'] as List<dynamic>? ?? [])
              .whereType<Map<String, dynamic>>()
              .map(UserPlaylist.fromJson)
              .toList(),
          recentTrackIds: (data['recentTrackIds'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList(),
        );
      }
    } catch (_) {}

    return const LibrarySnapshot(
      tracks: {},
      likedIds: [],
      playlists: [],
      recentTrackIds: [],
    );
  }

  Future<void> saveLibrary(LibrarySnapshot snap) async {
    final payload = {
      'tracks': snap.tracks.map((k, v) => MapEntry(k, v.toJson())),
      'likedIds': snap.likedIds,
      'playlists': snap.playlists.map((p) => p.toJson()).toList(),
      'recentTrackIds': snap.recentTrackIds,
    };
    await _libraryFile.writeAsString(json.encode(payload));
  }

  Future<void> deleteTrackAudio(Track track) async {
    if (track.localAudioPath != null && track.localAudioPath!.isNotEmpty) {
      final f = File(track.localAudioPath!);
      if (await f.exists()) {
        await f.delete();
      }
    }
  }
}
