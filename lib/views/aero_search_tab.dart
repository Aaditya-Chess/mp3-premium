import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/aero_theme.dart';
import '../models/track.dart';
import '../providers/library_provider.dart';
import '../services/yt_music_service.dart';
import '../widgets/aero_widgets.dart';

class AeroSearchTab extends StatefulWidget {
  const AeroSearchTab({super.key});

  @override
  State<AeroSearchTab> createState() => _AeroSearchTabState();
}

class _AeroSearchTabState extends State<AeroSearchTab> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  List<Track> _results = [];
  bool _loading = false;
  bool _hasSearched = false;

  @override
  void dispose() {
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    _focus.unfocus();
    final clean = q.trim();
    if (clean.isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _hasSearched = true;
    });

    final lib = context.read<LibraryProvider>();
    final yt = context.read<YtMusicService>();
    await lib.addSearchHistory(clean);
    final items = await yt.searchSongs(clean, limit: 24);

    if (mounted) {
      setState(() {
        _results = items;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              'Search Music',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AeroGlassCard(
              borderRadius: 26,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Songs, artists, or albums...',
                  hintStyle: const TextStyle(color: AeroColors.textMuted),
                  prefixIcon: const Icon(
                    CupertinoIcons.search,
                    color: Colors.white70,
                  ),
                  suffixIcon: _ctrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            CupertinoIcons.xmark_circle_fill,
                            color: Colors.white60,
                          ),
                          onPressed: () {
                            _ctrl.clear();
                            _focus.unfocus();
                            setState(() {
                              _results = [];
                              _hasSearched = false;
                            });
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(
                    child: CupertinoActivityIndicator(
                      radius: 13,
                      color: Colors.white,
                    ),
                  )
                : _hasSearched
                    ? _results.isEmpty
                        ? const Center(
                            child: Text(
                              'No matching songs found.',
                              style: TextStyle(color: AeroColors.textSecondary),
                            ),
                          )
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 155),
                            itemCount: _results.length,
                            itemBuilder: (_, i) => AeroTrackTile(
                              track: _results[i],
                              contextList: _results,
                            ),
                          )
                    : ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 155),
                        children: [
                          if (lib.recentSearches.isNotEmpty) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Recent Searches',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                TextButton(
                                  onPressed: lib.clearSearchHistory,
                                  child: const Text(
                                    'Clear',
                                    style: TextStyle(color: AeroColors.textSecondary),
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: lib.recentSearches.map((q) {
                                return GestureDetector(
                                  onTap: () {
                                    _ctrl.text = q;
                                    _search(q);
                                  },
                                  child: AeroGlassCard(
                                    borderRadius: 18,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      q,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ] else
                            const Padding(
                              padding: EdgeInsets.only(top: 48),
                              child: Center(
                                child: Text(
                                  'Search songs or artists',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AeroColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
