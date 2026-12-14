import 'package:audio_service/audio_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/aero_theme.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../widgets/aero_widgets.dart';

void showAeroNowPlaying(BuildContext context) {
  Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (_, __, ___) => const AeroNowPlayingScreen(),
      transitionsBuilder: (_, anim, __, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        );
      },
    ),
  );
}

class AeroNowPlayingScreen extends StatelessWidget {
  const AeroNowPlayingScreen({super.key});

  String _fmt(Duration d) {
    final total = d.inSeconds;
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final lib = context.watch<LibraryProvider>();
    final track = player.currentTrack;
    if (track == null) {
      return const Scaffold(body: Center(child: Text('Nothing playing')));
    }

    final resolved = lib.getTrackById(track.id) ?? track;
    final isLiked = lib.isLiked(resolved.id);
    final dlProgress = lib.downloadProgressFor(resolved.id);
    final totalMs = player.duration.inMilliseconds > 0
        ? player.duration.inMilliseconds.toDouble()
        : (resolved.durationMs > 0 ? resolved.durationMs.toDouble() : 1.0);
    final posMs = player.position.inMilliseconds.toDouble().clamp(0.0, totalMs);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AeroBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        CupertinoIcons.chevron_down,
                        color: Colors.white,
                        size: 26,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Column(
                        children: [
                          Text(
                            'MP3 Premium',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Made by Aaditya',
                            style: TextStyle(
                              fontSize: 11,
                              color: AeroColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        CupertinoIcons.text_badge_plus,
                        color: Colors.white,
                        size: 23,
                      ),
                      onPressed: () =>
                          _showAddToPlaylistSheet(context, lib, resolved),
                    ),
                  ],
                ),
                const Spacer(),
                AeroGlassCard(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(12),
                  child: AeroArtwork(
                    imageUrl: resolved.coverUrl,
                    size: MediaQuery.of(context).size.width * 0.72,
                    borderRadius: 20,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            resolved.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            resolved.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              color: AeroColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        isLiked
                            ? CupertinoIcons.heart_fill
                            : CupertinoIcons.heart,
                        color: isLiked ? AeroColors.mintFresh : Colors.white,
                        size: 25,
                      ),
                      onPressed: () => lib.toggleLike(resolved),
                    ),
                    if (dlProgress != null)
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          value: dlProgress,
                          strokeWidth: 2.4,
                          color: AeroColors.mintFresh,
                        ),
                      )
                    else
                      IconButton(
                        icon: Icon(
                          resolved.isDownloaded
                              ? CupertinoIcons.checkmark_circle_fill
                              : CupertinoIcons.cloud_download,
                          color: resolved.isDownloaded
                              ? AeroColors.mintFresh
                              : Colors.white,
                          size: 24,
                        ),
                        onPressed: () => resolved.isDownloaded
                            ? lib.deleteDownload(resolved)
                            : lib.downloadTrackOffline(resolved),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AeroColors.mintFresh,
                    inactiveTrackColor: Colors.white24,
                    thumbColor: Colors.white,
                    trackHeight: 4,
                  ),
                  child: Slider(
                    min: 0.0,
                    max: totalMs,
                    value: posMs,
                    onChanged: (v) =>
                        player.seek(Duration(milliseconds: v.round())),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _fmt(player.position),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AeroColors.textSecondary,
                        ),
                      ),
                      Text(
                        _fmt(
                          player.duration > Duration.zero
                              ? player.duration
                              : Duration(milliseconds: resolved.durationMs),
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AeroColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AeroGlassCard(
                  borderRadius: 34,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: Icon(
                          CupertinoIcons.shuffle,
                          color: player.shuffle
                              ? AeroColors.mintFresh
                              : Colors.white70,
                          size: 21,
                        ),
                        onPressed: player.toggleShuffle,
                      ),
                      IconButton(
                        icon: const Icon(
                          CupertinoIcons.backward_end_fill,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: player.previous,
                      ),
                      AeroGlossButton(
                        borderRadius: 34,
                        padding: const EdgeInsets.all(16),
                        onTap: player.togglePlayPause,
                        child: player.isLoading
                            ? const SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                player.isPlaying
                                    ? CupertinoIcons.pause_fill
                                    : CupertinoIcons.play_fill,
                                color: Colors.white,
                                size: 28,
                              ),
                      ),
                      IconButton(
                        icon: const Icon(
                          CupertinoIcons.forward_end_fill,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: player.next,
                      ),
                      IconButton(
                        icon: Icon(
                          player.repeatMode == AudioServiceRepeatMode.one
                              ? CupertinoIcons.repeat_1
                              : CupertinoIcons.repeat,
                          color:
                              player.repeatMode != AudioServiceRepeatMode.none
                                  ? AeroColors.mintFresh
                                  : Colors.white70,
                          size: 22,
                        ),
                        onPressed: player.cycleRepeatMode,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddToPlaylistSheet(
    BuildContext context,
    LibraryProvider lib,
    dynamic track,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xEE083D66),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Add to Playlist',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            if (lib.playlists.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Create a playlist in Library tab first.',
                  style: TextStyle(color: AeroColors.textSecondary),
                ),
              )
            else
              ...lib.playlists.map(
                (pl) => ListTile(
                  title: Text(
                    pl.name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () async {
                    await lib.addTrackToPlaylist(pl.id, track);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
