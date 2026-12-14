import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/aero_theme.dart';
import '../providers/player_provider.dart';
import '../widgets/aero_widgets.dart';
import 'aero_home_tab.dart';
import 'aero_library_tab.dart';
import 'aero_now_playing.dart';
import 'aero_search_tab.dart';

class AeroShell extends StatefulWidget {
  const AeroShell({super.key});

  @override
  State<AeroShell> createState() => _AeroShellState();
}

class _AeroShellState extends State<AeroShell> {
  int _index = 0;
  String? _lastError;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 40;

    if (player.errorMessage != null && player.errorMessage != _lastError) {
      _lastError = player.errorMessage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(player.errorMessage!)),
        );
      });
    }

    return AeroBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _index,
                children: const [
                  AeroHomeTab(),
                  AeroSearchTab(),
                  AeroLibraryTab(),
                ],
              ),
            ),
            if (!keyboardOpen)
              Positioned(
                left: 12,
                right: 12,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (player.currentTrack != null) ...[
                          GestureDetector(
                            onTap: () => showAeroNowPlaying(context),
                            child: AeroGlassCard(
                              borderRadius: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  AeroArtwork(
                                    imageUrl: player.currentTrack!.coverUrl,
                                    size: 42,
                                    borderRadius: 10,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          player.currentTrack!.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          player.currentTrack!.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AeroColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      player.isPlaying
                                          ? CupertinoIcons.pause_fill
                                          : CupertinoIcons.play_fill,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                    onPressed: player.togglePlayPause,
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      CupertinoIcons.forward_end_fill,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    onPressed: player.next,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        AeroGlassCard(
                          borderRadius: 26,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _navBtn(0, CupertinoIcons.house_fill, 'Home'),
                              _navBtn(1, CupertinoIcons.search, 'Search'),
                              _navBtn(2, CupertinoIcons.music_albums_fill,
                                  'Library'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _navBtn(int i, IconData icon, String label) {
    final active = _index == i;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _index = i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: active ? AeroColors.mintFresh : Colors.white70,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AeroColors.mintFresh : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
