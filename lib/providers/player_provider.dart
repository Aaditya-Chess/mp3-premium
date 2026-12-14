import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import '../services/aero_audio_handler.dart';
import 'library_provider.dart';

class PlayerProvider extends ChangeNotifier {
  final AeroAudioHandler handler;
  final LibraryProvider library;

  Track? _currentTrack;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _errorMessage;

  late final StreamSubscription _trackSub;
  late final StreamSubscription _posSub;
  late final StreamSubscription _durSub;
  late final StreamSubscription _stateSub;
  late final StreamSubscription _errSub;

  PlayerProvider({
    required this.handler,
    required this.library,
  }) {
    _trackSub = handler.currentTrackStream.listen((t) {
      _currentTrack = t;
      notifyListeners();
    });
    _posSub = handler.positionStream.listen((p) {
      _position = p;
      notifyListeners();
    });
    _durSub = handler.durationStream.listen((d) {
      _duration = d ?? Duration.zero;
      notifyListeners();
    });
    _stateSub = handler.playerStateStream.listen((s) {
      _isPlaying = s.playing;
      _isLoading = s.processingState == ProcessingState.loading ||
          s.processingState == ProcessingState.buffering;
      notifyListeners();
    });
    _errSub = handler.errorStream.listen((err) {
      _errorMessage = err;
      notifyListeners();
    });
  }

  Track? get currentTrack => _currentTrack;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  Duration get position => _position;
  Duration get duration => _duration;
  String? get errorMessage => _errorMessage;
  bool get shuffle => handler.shuffle;
  AudioServiceRepeatMode get repeatMode => handler.repeatMode;
  Duration? get loopStart => handler.loopStart;
  Duration? get loopEnd => handler.loopEnd;
  bool get hasSectionLoop => handler.hasSectionLoop;

  void setSectionLoop(Duration start, Duration end) {
    handler.setSectionLoop(start, end);
    notifyListeners();
  }

  void clearSectionLoop() {
    handler.clearSectionLoop();
    notifyListeners();
  }

  Future<void> playTrack(Track track, {List<Track>? contextList}) async {
    await library.recordPlay(track);
    await handler.playTrack(track, contextList: contextList);
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await handler.pause();
    } else {
      await handler.play();
    }
  }

  Future<void> seek(Duration pos) => handler.seek(pos);
  Future<void> next() => handler.skipToNext();
  Future<void> previous() => handler.skipToPrevious();

  Future<void> toggleShuffle() async {
    await handler.setShuffleMode(
      handler.shuffle
          ? AudioServiceShuffleMode.none
          : AudioServiceShuffleMode.all,
    );
    notifyListeners();
  }

  Future<void> cycleRepeatMode() async {
    final next = switch (handler.repeatMode) {
      AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
      AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
      _ => AudioServiceRepeatMode.none,
    };
    await handler.setRepeatMode(next);
    notifyListeners();
  }

  @override
  void dispose() {
    _trackSub.cancel();
    _posSub.cancel();
    _durSub.cancel();
    _stateSub.cancel();
    _errSub.cancel();
    super.dispose();
  }
}
