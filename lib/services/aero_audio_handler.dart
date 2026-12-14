import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import 'yt_music_service.dart';

class AeroAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  final YtMusicService ytMusic;
  final AudioPlayer _player = AudioPlayer();

  List<Track> _queueTracks = [];
  int _currentIndex = -1;
  bool _shuffle = false;
  AudioServiceRepeatMode _repeatMode = AudioServiceRepeatMode.all;
  bool _advancing = false;
  int _loadGeneration = 0;

  Duration? _loopStart;
  Duration? _loopEnd;
  StreamSubscription<Duration>? _abSub;
  bool _abSeeking = false;

  Duration? get loopStart => _loopStart;
  Duration? get loopEnd => _loopEnd;
  bool get hasSectionLoop =>
      _loopStart != null && _loopEnd != null && _loopEnd! > _loopStart!;

  final StreamController<Track?> _currentTrackCtrl =
      StreamController<Track?>.broadcast();
  final StreamController<String?> _errorCtrl =
      StreamController<String?>.broadcast();

  Stream<Track?> get currentTrackStream => _currentTrackCtrl.stream;
  Stream<String?> get errorStream => _errorCtrl.stream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  Track? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queueTracks.length)
          ? _queueTracks[_currentIndex]
          : null;

  List<Track> get queueTracks => List.unmodifiable(_queueTracks);
  int get currentIndex => _currentIndex;
  bool get shuffle => _shuffle;
  AudioServiceRepeatMode get repeatMode => _repeatMode;

  AeroAudioHandler({required this.ytMusic}) {
    _initSession();
    _player.playbackEventStream.listen(_broadcastState);
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _handleTrackCompleted();
      }
    });
  }

  Future<void> _initSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  void setSectionLoop(Duration start, Duration end) {
    if (end <= start) return;
    _loopStart = start;
    _loopEnd = end;
    _abSub?.cancel();
    _abSub = _player.positionStream.listen((pos) async {
      if (_abSeeking || _loopStart == null || _loopEnd == null) return;
      if (pos >= _loopEnd!) {
        _abSeeking = true;
        try {
          await _player.seek(_loopStart!);
        } finally {
          _abSeeking = false;
        }
      }
    });
    if (_player.position < start || _player.position >= end) {
      unawaited(_player.seek(start));
    }
  }

  void clearSectionLoop() {
    _loopStart = null;
    _loopEnd = null;
    _abSub?.cancel();
    _abSub = null;
  }

  Future<void> playTrack(
    Track track, {
    List<Track>? contextList,
  }) async {
    if (contextList != null && contextList.isNotEmpty) {
      _queueTracks = List<Track>.from(contextList);
      _currentIndex = _queueTracks.indexWhere((t) => t.id == track.id);
      if (_currentIndex == -1) {
        _queueTracks.insert(0, track);
        _currentIndex = 0;
      }
    } else {
      final idx = _queueTracks.indexWhere((t) => t.id == track.id);
      if (idx != -1) {
        _currentIndex = idx;
      } else {
        _queueTracks = [track];
        _currentIndex = 0;
      }
    }
    await _loadAndPlayCurrent();
  }

  Future<void> _loadAndPlayCurrent() async {
    final track = currentTrack;
    if (track == null) return;
    clearSectionLoop();
    final myGen = ++_loadGeneration;
    _currentTrackCtrl.add(track);
    _errorCtrl.add(null);

    mediaItem.add(
      MediaItem(
        id: track.id,
        title: track.title,
        artist: track.artist,
        album: track.album.isNotEmpty ? track.album : 'MP3 Premium',
        duration: track.durationMs > 0
            ? Duration(milliseconds: track.durationMs)
            : null,
        artUri: track.coverUrl.isNotEmpty ? Uri.tryParse(track.coverUrl) : null,
      ),
    );

    try {
      await _player.stop();
      if (myGen != _loadGeneration) return;

      if (track.isDownloaded && File(track.localAudioPath!).existsSync()) {
        await _player.setAudioSource(
          AudioSource.file(track.localAudioPath!),
        );
      } else {
        final resolved = await ytMusic.resolveAudioStream(track);
        if (myGen != _loadGeneration) return;
        if (resolved == null) {
          _errorCtrl.add('Could not play ${track.title}');
          return;
        }
        try {
          await _player.setAudioSource(
            AudioSource.uri(
              Uri.parse(resolved.url),
              headers: const {
                'User-Agent': 'ExoPlayerLib/2.18.1',
              },
            ),
          );
        } catch (_) {
          // Retry through local loopback HTTP proxy if ExoPlayer blocks remote URI
          final proxyUrl =
              await ytMusic.createLocalProxyForVideo(resolved.videoId);
          if (myGen != _loadGeneration) return;
          if (proxyUrl == null) rethrow;
          await _player.setAudioSource(AudioSource.uri(Uri.parse(proxyUrl)));
        }
      }
      if (myGen != _loadGeneration) return;
      await _player.play();
    } catch (e) {
      if (track.videoId != null) {
        ytMusic.invalidateStreamCache(track.videoId!);
      }
      _errorCtrl.add('Playback error: $e');
    }
  }

  Future<void> _handleTrackCompleted() async {
    if (_advancing) return;
    _advancing = true;
    try {
      if (_repeatMode == AudioServiceRepeatMode.one) {
        await _player.seek(Duration.zero);
        await _player.play();
        return;
      }
      await skipToNext();
    } finally {
      _advancing = false;
    }
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (_queueTracks.isEmpty) return;
    if (_shuffle && _queueTracks.length > 1) {
      var nextIdx = _currentIndex;
      final rng = Random();
      while (nextIdx == _currentIndex) {
        nextIdx = rng.nextInt(_queueTracks.length);
      }
      _currentIndex = nextIdx;
    } else if (_currentIndex + 1 < _queueTracks.length) {
      _currentIndex++;
    } else if (_repeatMode == AudioServiceRepeatMode.all) {
      _currentIndex = 0;
    } else {
      await _player.pause();
      await _player.seek(Duration.zero);
      return;
    }
    await _loadAndPlayCurrent();
  }

  @override
  Future<void> skipToPrevious() async {
    if (_queueTracks.isEmpty) return;
    if (_player.position.inSeconds > 4) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_currentIndex > 0) {
      _currentIndex--;
    } else {
      _currentIndex = _queueTracks.length - 1;
    }
    await _loadAndPlayCurrent();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    _repeatMode = repeatMode;
    _broadcastState(_player.playbackEvent);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    _shuffle = shuffleMode != AudioServiceShuffleMode.none;
    _broadcastState(_player.playbackEvent);
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[_player.processingState]!,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        repeatMode: _repeatMode,
        shuffleMode: _shuffle
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
        queueIndex: _currentIndex >= 0 ? _currentIndex : null,
      ),
    );
  }
}
