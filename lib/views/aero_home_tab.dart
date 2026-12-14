import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/aero_theme.dart';
import '../models/track.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../widgets/aero_widgets.dart';

class AeroHomeTab extends StatefulWidget {
  const AeroHomeTab({super.key});

  @override
  State<AeroHomeTab> createState() => _AeroHomeTabState();
}

class _AeroHomeTabState extends State<AeroHomeTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LibraryProvider>().loadHomeSections();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final player = context.watch<PlayerProvider>();

    return RefreshIndicator(
      color: AeroColors.mintFresh,
      backgroundColor: const Color(0xFF0A66A6),
      onRefresh: () => lib.loadHomeSections(forceRefresh: true),
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.only(bottom: 155),
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: AeroGlassCard(
                borderRadius: 24,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [AeroColors.aquaBright, AeroColors.mintFresh],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: Colors.white70),
                      ),
                      child: const Icon(
                        CupertinoIcons.music_note_2,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'MP3 Premium',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          GestureDetector(
                            onTap: () => launchUrl(
                              Uri.parse(
                                'https://www.instagram.com/aadityachess_/?utm_source=ig_web_button_share_sheet',
                              ),
                              mode: LaunchMode.externalApplication,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Made by Aaditya',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AeroColors.mintFresh,
                                  ),
                                ),
                                SizedBox(width: 5),
                                Text(
                                  '• @aadityachess_',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AeroColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (lib.recentTracks.isNotEmpty) ...[
            _sectionHeader('Recently Played'),
            SizedBox(
              height: 188,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: lib.recentTracks.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (ctx, idx) {
                  final t = lib.recentTracks[idx];
                  return _AeroSquareCard(
                    track: t,
                    listContext: lib.recentTracks,
                    onTap: () =>
                        player.playTrack(t, contextList: lib.recentTracks),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (lib.homeLoading && lib.homeSections.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: CupertinoActivityIndicator(
                  radius: 14,
                  color: Colors.white,
                ),
              ),
            )
          else
            for (final sec in lib.homeSections) ...[
              _sectionHeader(sec.title),
              SizedBox(
                height: 188,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sec.tracks.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (ctx, idx) {
                    final t = sec.tracks[idx];
                    return _AeroSquareCard(
                      track: t,
                      listContext: sec.tracks,
                      onTap: () =>
                          player.playTrack(t, contextList: sec.tracks),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          shadows: [
            Shadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
      ),
    );
  }
}

class _AeroSquareCard extends StatelessWidget {
  final Track track;
  final List<Track> listContext;
  final VoidCallback onTap;

  const _AeroSquareCard({
    required this.track,
    required this.listContext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AeroGlassCard(
        borderRadius: 20,
        padding: const EdgeInsets.all(9),
        child: SizedBox(
          width: 122,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AeroArtwork(
                imageUrl: track.coverUrl,
                size: 122,
                borderRadius: 14,
              ),
              const SizedBox(height: 7),
              Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                track.artist,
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
      ),
    );
  }
}
