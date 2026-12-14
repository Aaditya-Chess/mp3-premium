import 'package:flutter_test/flutter_test.dart';
import 'package:mp3_premium/models/playlist.dart';
import 'package:mp3_premium/models/track.dart';

void main() {
  test('Track serializes and formats duration', () {
    const t = Track(
      id: 'yt_abc',
      videoId: 'abc',
      title: 'Aero Breeze',
      artist: 'Frutiger',
      durationMs: 185000,
    );
    final copy = Track.fromJson(t.toJson());
    expect(copy.id, 'yt_abc');
    expect(copy.formattedDuration, '3:05');
  });

  test('UserPlaylist round-trips JSON cleanly', () {
    const pl = UserPlaylist(
      id: 'pl_1',
      name: 'Chill Mix',
      trackIds: ['yt_1', 'yt_2'],
    );
    final copy = UserPlaylist.fromJson(pl.toJson());
    expect(copy.name, 'Chill Mix');
    expect(copy.trackIds.length, 2);
  });
}
