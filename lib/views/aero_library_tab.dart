import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/aero_theme.dart';
import '../models/playlist.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../widgets/aero_widgets.dart';

class AeroLibraryTab extends StatefulWidget {
  const AeroLibraryTab({super.key});

  @override
  State<AeroLibraryTab> createState() => _AeroLibraryTabState();
}

class _AeroLibraryTabState extends State<AeroLibraryTab> {
  int _filter = 0; // 0 = Liked, 1 = Offline, 2 = Playlists

  Future<void> _showCreatePlaylistDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: const Color(0xFF0A4D7C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('New Playlist'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Playlist name...',
            hintStyle: TextStyle(color: AeroColors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AeroColors.mintFresh,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(dCtx, ctrl.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty && context.mounted) {
      await context.read<LibraryProvider>().createPlaylist(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final player = context.watch<PlayerProvider>();

    final liked = lib.likedTracks;
    final offline = lib.downloadedTracks;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                const Text(
                  'Your Library',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    CupertinoIcons.plus_circle_fill,
                    color: AeroColors.mintFresh,
                    size: 26,
                  ),
                  onPressed: () => _showCreatePlaylistDialog(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _chip('Liked (${liked.length})', 0),
                const SizedBox(width: 8),
                _chip('Offline (${offline.length})', 1),
                const SizedBox(width: 8),
                _chip('Playlists (${lib.playlists.length})', 2),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _filter == 0
                ? (liked.isEmpty
                    ? _empty('No liked songs yet')
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 155),
                        itemCount: liked.length,
                        itemBuilder: (_, i) => AeroTrackTile(
                          track: liked[i],
                          contextList: liked,
                        ),
                      ))
                : _filter == 1
                    ? (offline.isEmpty
                        ? _empty('No offline downloads yet')
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 155),
                            itemCount: offline.length,
                            itemBuilder: (_, i) => AeroTrackTile(
                              track: offline[i],
                              contextList: offline,
                            ),
                          ))
                    : (lib.playlists.isEmpty
                        ? _empty('No playlists yet')
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 155),
                            itemCount: lib.playlists.length,
                            itemBuilder: (_, i) {
                              final pl = lib.playlists[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: AeroGlassCard(
                                  borderRadius: 20,
                                  child: ListTile(
                                    leading: AeroArtwork(
                                      imageUrl: pl.coverUrl ?? '',
                                      size: 48,
                                    ),
                                    title: Text(
                                      pl.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${pl.trackIds.length} songs',
                                      style: const TextStyle(
                                        color: AeroColors.textSecondary,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        CupertinoIcons.delete,
                                        color: Colors.white60,
                                        size: 19,
                                      ),
                                      onPressed: () =>
                                          lib.deletePlaylist(pl.id),
                                    ),
                                    onTap: () => _openPlaylistModal(
                                      context,
                                      lib,
                                      player,
                                      pl,
                                    ),
                                  ),
                                ),
                              );
                            },
                          )),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, int idx) {
    final active = _filter == idx;
    return GestureDetector(
      onTap: () => setState(() => _filter = idx),
      child: AeroGlassCard(
        borderRadius: 20,
        opacity: active ? 1.45 : 0.75,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: active ? AeroColors.mintFresh : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _empty(String msg) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AeroColors.textSecondary),
          ),
        ),
      );

  void _openPlaylistModal(
    BuildContext context,
    LibraryProvider lib,
    PlayerProvider player,
    UserPlaylist pl,
  ) {
    final tracks = lib.getPlaylistTracks(pl);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xEE083D66),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    pl.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  if (tracks.isNotEmpty)
                    AeroGlossButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        player.playTrack(tracks.first, contextList: tracks);
                      },
                      child: const Text(
                        'Play All',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (tracks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No songs yet. Add tracks from Now Playing.',
                  style: TextStyle(color: AeroColors.textSecondary),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: tracks.length,
                  itemBuilder: (_, i) => AeroTrackTile(
                    track: tracks[i],
                    contextList: tracks,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
