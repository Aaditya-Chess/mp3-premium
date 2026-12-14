import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/aero_theme.dart';
import '../models/track.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';

/// Fullscreen Frutiger Aero sky-to-ocean gradient with translucent bokeh bubbles.
class AeroBackdrop extends StatelessWidget {
  final Widget child;
  const AeroBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF149BE0),
                  Color(0xFF0A66A6),
                  Color(0xFF064473),
                  Color(0xFF042744),
                ],
                stops: [0.0, 0.35, 0.72, 1.0],
              ),
            ),
          ),
        ),
        // Sunlit mint/aqua aurora glow
        Positioned(
          top: -90,
          right: -60,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AeroColors.mintFresh.withOpacity(0.36),
                  AeroColors.aquaBright.withOpacity(0.14),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        // Floating translucent Aero bubbles
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _AeroBubblesPainter()),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _AeroBubblesPainter extends CustomPainter {
  const _AeroBubblesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bubbles = [
      (Offset(size.width * 0.14, size.height * 0.18), 46.0, 0.14),
      (Offset(size.width * 0.85, size.height * 0.25), 62.0, 0.12),
      (Offset(size.width * 0.72, size.height * 0.62), 38.0, 0.10),
      (Offset(size.width * 0.20, size.height * 0.74), 54.0, 0.11),
      (Offset(size.width * 0.50, size.height * 0.42), 24.0, 0.08),
    ];

    for (final b in bubbles) {
      final fill = Paint()
        ..shader = ui.Gradient.radial(
          b.$1 - Offset(b.$2 * 0.3, b.$2 * 0.3),
          b.$2 * 1.1,
          [
            Colors.white.withOpacity(b.$3 * 1.8),
            AeroColors.aquaBright.withOpacity(b.$3 * 0.7),
            Colors.transparent,
          ],
          const [0.0, 0.65, 1.0],
        );
      canvas.drawCircle(b.$1, b.$2, fill);

      final rim = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withOpacity(b.$3 * 1.6);
      canvas.drawCircle(b.$1, b.$2, rim);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Classic Frutiger Aero frosted glass container with top specular sheen.
class AeroGlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double opacity;

  const AeroGlassCard({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.padding,
    this.opacity = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AeroColors.glassFillTop.withOpacity(0.32 * opacity),
                AeroColors.glassFillBottom.withOpacity(0.14 * opacity),
              ],
            ),
            border: Border.all(
              color: Colors.white.withOpacity(0.38),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Glossy gel capsule/orb button with top glass highlight.
class AeroGlossButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const AeroGlossButton({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = 26,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF42E8FF),
              Color(0xFF14B8E8),
              Color(0xFF16D884),
            ],
          ),
          border: Border.all(color: Colors.white.withOpacity(0.65), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AeroColors.aquaBright.withOpacity(0.42),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 2,
              left: 8,
              right: 8,
              height: 12,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(0.65),
                      Colors.white.withOpacity(0.05),
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class AeroArtwork extends StatelessWidget {
  final String imageUrl;
  final double size;
  final double borderRadius;

  const AeroArtwork({
    super.key,
    required this.imageUrl,
    this.size = 52,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: Colors.white.withOpacity(0.45), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.24),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: imageUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => _placeholder(),
                errorWidget: (_, __, ___) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1CC8EE), Color(0xFF0B5C94)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(
        CupertinoIcons.music_note_2,
        color: Colors.white.withOpacity(0.85),
        size: size * 0.45,
      ),
    );
  }
}

class AeroTrackTile extends StatelessWidget {
  final Track track;
  final List<Track> contextList;

  const AeroTrackTile({
    super.key,
    required this.track,
    required this.contextList,
  });

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final player = context.watch<PlayerProvider>();
    final resolved = lib.getTrackById(track.id) ?? track;
    final isCurrent = player.currentTrack?.id == resolved.id;
    final isLiked = lib.isLiked(resolved.id);
    final dlProgress = lib.downloadProgressFor(resolved.id);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => player.playTrack(resolved, contextList: contextList),
        child: AeroGlassCard(
          borderRadius: 18,
          opacity: isCurrent ? 1.25 : 0.9,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              AeroArtwork(imageUrl: resolved.coverUrl, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resolved.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: isCurrent
                            ? AeroColors.mintFresh
                            : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (resolved.isDownloaded) ...[
                          const Icon(
                            CupertinoIcons.arrow_down_circle_fill,
                            size: 13,
                            color: AeroColors.mintFresh,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            resolved.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AeroColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  color: isLiked ? AeroColors.mintFresh : Colors.white70,
                  size: 19,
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
                        : Colors.white70,
                    size: 20,
                  ),
                  onPressed: () async {
                    if (resolved.isDownloaded) {
                      await lib.deleteDownload(resolved);
                    } else {
                      final ok = await lib.downloadTrackOffline(resolved);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Saved offline: ${resolved.title}'
                                  : 'Download failed',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
