import 'dart:async';
import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class LocalStreamProxy {
  HttpServer? _server;
  final Map<String, ({AudioOnlyStreamInfo info, YoutubeExplode yt})> _entries =
      {};
  final Map<String, File> _tempFiles = {};

  Future<int> _ensureStarted() async {
    if (_server != null) return _server!.port;
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen(_handleRequest);
    return _server!.port;
  }

  Future<Uri> registerStream(
    String videoId,
    AudioOnlyStreamInfo info,
    YoutubeExplode yt,
  ) async {
    final port = await _ensureStarted();
    _entries[videoId] = (info: info, yt: yt);
    return Uri.parse('http://127.0.0.1:$port/stream/$videoId');
  }

  Future<void> _handleRequest(HttpRequest req) async {
    try {
      final segments = req.uri.pathSegments;
      if (segments.length < 2 || segments[0] != 'stream') {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        return;
      }

      final videoId = segments[1];
      final entry = _entries[videoId];
      if (entry == null) {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        return;
      }

      var file = _tempFiles[videoId];
      final mime = entry.info.container == StreamContainer.mp4
          ? 'audio/mp4'
          : 'audio/webm';
      final knownTotal = entry.info.size.totalBytes;

      final rangeHeader = req.headers.value(HttpHeaders.rangeHeader);
      int start = 0;
      int? requestedEnd;
      if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
        final spec = rangeHeader.substring(6).split('-');
        start = int.tryParse(spec[0]) ?? 0;
        if (spec.length > 1 && spec[1].isNotEmpty) {
          requestedEnd = int.tryParse(spec[1]);
        }
      }

      if ((file == null || !await file.exists() || await file.length() == 0) &&
          start == 0 &&
          knownTotal > 0) {
        final clampedEnd =
            (requestedEnd ?? (knownTotal - 1)).clamp(0, knownTotal - 1);
        final length = clampedEnd + 1;
        req.response.bufferOutput = false;
        req.response.headers.set('Content-Type', mime);
        req.response.headers.set('Accept-Ranges', 'bytes');
        if (rangeHeader != null) {
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes 0-$clampedEnd/$knownTotal',
          );
        } else {
          req.response.statusCode = HttpStatus.ok;
        }
        req.response.contentLength = length;

        final tmpDir = Directory.systemTemp;
        final ext =
            entry.info.container == StreamContainer.mp4 ? 'm4a' : 'webm';
        final targetFile = File('${tmpDir.path}/mp3p_proxy_$videoId.$ext');
        final part = File('${targetFile.path}.part');
        final sink = part.openWrite();
        var written = 0;
        var clientClosed = false;
        try {
          await for (final chunk
              in entry.yt.videos.streamsClient.get(entry.info)) {
            sink.add(chunk);
            if (!clientClosed && written < length) {
              final remaining = length - written;
              final toSend = chunk.length <= remaining
                  ? chunk
                  : chunk.sublist(0, remaining);
              try {
                req.response.add(toSend);
              } catch (_) {
                clientClosed = true;
              }
            }
            written += chunk.length;
          }
          await sink.flush();
          await sink.close();
          if (written >= knownTotal) {
            if (await targetFile.exists()) await targetFile.delete();
            await part.rename(targetFile.path);
            _tempFiles[videoId] = targetFile;
          }
        } catch (_) {
          try {
            await sink.close();
          } catch (_) {}
        }
        if (!clientClosed) {
          try {
            await req.response.close();
          } catch (_) {}
        }
        return;
      }

      if (file == null || !await file.exists() || await file.length() == 0) {
        final tmpDir = Directory.systemTemp;
        final ext =
            entry.info.container == StreamContainer.mp4 ? 'm4a' : 'webm';
        file = File('${tmpDir.path}/mp3p_proxy_$videoId.$ext');
        final part = File('${file.path}.part');
        final sink = part.openWrite();
        try {
          await for (final chunk
              in entry.yt.videos.streamsClient.get(entry.info)) {
            sink.add(chunk);
          }
          await sink.flush();
        } finally {
          await sink.close();
        }
        if (await file.exists()) await file.delete();
        await part.rename(file.path);
        _tempFiles[videoId] = file;
      }

      final totalLen = await file.length();
      req.response.headers.set('Content-Type', mime);
      req.response.headers.set('Accept-Ranges', 'bytes');

      if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
        final end = requestedEnd ?? (totalLen - 1);
        final clampedEnd = end.clamp(start, totalLen - 1);
        final length = clampedEnd - start + 1;

        req.response.statusCode = HttpStatus.partialContent;
        req.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-$clampedEnd/$totalLen',
        );
        req.response.contentLength = length;
        await req.response.addStream(file.openRead(start, clampedEnd + 1));
      } else {
        req.response.statusCode = HttpStatus.ok;
        req.response.contentLength = totalLen;
        await req.response.addStream(file.openRead());
      }
      await req.response.close();
    } catch (_) {
      try {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    await _server?.close(force: true);
    _server = null;
  }
}

Future<bool> probeStreamUrl(String url, {Map<String, String>? headers}) async {
  final client = HttpClient();
  client.connectionTimeout = const Duration(seconds: 4);
  StreamSubscription<List<int>>? sub;
  try {
    final req = await client.getUrl(Uri.parse(url));
    req.headers.set('Range', 'bytes=0-');
    req.headers.set('User-Agent', 'ExoPlayerLib/2.18.1');
    headers?.forEach((k, v) => req.headers.set(k, v));
    final resp = await req.close().timeout(const Duration(seconds: 4));
    if (resp.statusCode != 200 && resp.statusCode != 206) {
      return false;
    }

    final completer = Completer<bool>();
    sub = resp.listen(
      (chunk) {
        if (!completer.isCompleted) {
          completer.complete(chunk.isNotEmpty);
        }
        sub?.cancel();
      },
      onError: (_) {
        if (!completer.isCompleted) completer.complete(false);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete(false);
      },
      cancelOnError: true,
    );

    return await completer.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () => false,
    );
  } catch (_) {
    return false;
  } finally {
    await sub?.cancel().catchError((_) {});
    client.close(force: true);
  }
}
