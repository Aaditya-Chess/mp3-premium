import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/aero_theme.dart';
import 'providers/library_provider.dart';
import 'providers/player_provider.dart';
import 'services/aero_audio_handler.dart';
import 'services/local_storage_service.dart';
import 'services/yt_music_service.dart';
import 'views/aero_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final storage = LocalStorageService();
  await storage.init();

  final ytMusic = YtMusicService();
  unawaited(ytMusic.warmUpVisitorData());
  final audioHandler = await AudioService.init(
    builder: () => AeroAudioHandler(ytMusic: ytMusic),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.mp3premium.app.playback',
      androidNotificationChannelName: 'MP3 Premium Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  final libraryProvider = LibraryProvider(
    storage: storage,
    ytMusic: ytMusic,
  );
  await libraryProvider.load();

  final playerProvider = PlayerProvider(
    handler: audioHandler,
    library: libraryProvider,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<LocalStorageService>.value(value: storage),
        Provider<YtMusicService>.value(value: ytMusic),
        ChangeNotifierProvider<LibraryProvider>.value(value: libraryProvider),
        ChangeNotifierProvider<PlayerProvider>.value(value: playerProvider),
      ],
      child: MaterialApp(
        title: 'MP3 Premium',
        debugShowCheckedModeBanner: false,
        theme: AeroTheme.theme,
        home: const AeroShell(),
      ),
    ),
  );
}
