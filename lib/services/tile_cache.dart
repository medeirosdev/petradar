import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';

import '../theme/app_theme.dart';

/// Cache do mapa salvo no aparelho.
///
/// Cada pedaço do mapa (tile) baixado com internet fica gravado em disco.
/// Sem internet (por exemplo, conectado só na rede da coleira), o mapa
/// continua aparecendo com o que já foi salvo.
class TileCache {
  TileCache._();
  static final TileCache instance = TileCache._();

  static const _channel = MethodChannel('petsafe/native');
  static const _userAgent = 'flutter_map (com.petsafe.petsafe_collar)';

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 6);

  /// false quando o último download do mapa falhou (sem internet).
  final ValueNotifier<bool> online = ValueNotifier(true);

  Directory? _dir;
  bool _prefetching = false;
  double? _prefetchLat;
  double? _prefetchLng;
  DateTime? _lastPrefetchTry;

  Future<Directory> _cacheDir() async {
    if (_dir != null) return _dir!;
    String base;
    try {
      base =
          await _channel.invokeMethod<String>('filesDir') ??
          Directory.systemTemp.path;
    } catch (_) {
      base = Directory.systemTemp.path;
    }
    // Cache antigo (CARTO) tinha imagens "API KEY REQUIRED": apaga
    final old = Directory('$base/map_tiles');
    if (await old.exists()) {
      await old.delete(recursive: true).catchError((_) => old);
    }
    _dir = await Directory('$base/map_tiles_osm').create(recursive: true);
    return _dir!;
  }

  Future<File> _file(int z, int x, int y) async {
    final dir = await _cacheDir();
    return File('${dir.path}/${z}_${x}_$y.png');
  }

  String _url(int z, int x, int y) {
    return mapTileUrl
        .replaceAll('{z}', '$z')
        .replaceAll('{x}', '$x')
        .replaceAll('{y}', '$y')
        .replaceAll('{r}', '');
  }

  Future<Uint8List?> _download(String url) async {
    final bytes = await _fetch(url);
    online.value = bytes != null;
    return bytes;
  }

  Future<Uint8List?> _fetch(String url) async {
    // No Android o download sai pela rede que tem internet de verdade
    // (dados móveis), mesmo conectado no Wi-Fi da coleira.
    if (Platform.isAndroid) {
      try {
        return await _channel
            .invokeMethod<Uint8List>('internetGet', {
              'url': url,
              'userAgent': _userAgent,
            })
            .timeout(const Duration(seconds: 15));
      } on MissingPluginException {
        // segue para o HttpClient abaixo
      } catch (_) {
        return null;
      }
    }
    try {
      final req = await _client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      final res = await req.close().timeout(const Duration(seconds: 10));
      final type = res.headers.contentType?.primaryType;
      if (res.statusCode != 200 || type != 'image') return null;
      return await consolidateHttpClientResponseBytes(res);
    } catch (_) {
      return null;
    }
  }

  /// Retorna o tile do disco; se não tiver, baixa e salva.
  Future<Uint8List> load(int z, int x, int y, String url) async {
    final file = await _file(z, x, y);
    if (await file.exists()) return file.readAsBytes();

    final bytes = await _download(url);
    if (bytes == null) {
      throw Exception('Tile $z/$x/$y indisponível sem internet');
    }
    await file.writeAsBytes(bytes, flush: true);
    return bytes;
  }

  /// Baixa a região em volta do pet (raio ~1 km, zoom 12 a 16) para o
  /// mapa funcionar depois sem internet. Só roda quando há internet.
  /// (A política do OpenStreetMap não permite baixar áreas grandes nem
  /// zoom 17+ antecipadamente; esses ficam salvos conforme são vistos.)
  Future<void> prefetchAround(double lat, double lng) async {
    if (_prefetching) return;

    // Já baixou perto daqui
    if (_prefetchLat != null &&
        (lat - _prefetchLat!).abs() < 0.01 &&
        (lng - _prefetchLng!).abs() < 0.01) {
      return;
    }
    // Sem internet na última tentativa: espera 1 minuto para tentar de novo
    if (_lastPrefetchTry != null &&
        DateTime.now().difference(_lastPrefetchTry!) <
            const Duration(minutes: 1)) {
      return;
    }

    _prefetching = true;
    _lastPrefetchTry = DateTime.now();
    try {
      const radiusKm = 1.0;
      final dLat = radiusKm / 111.0;
      final dLng = radiusKm / (111.0 * math.cos(lat * math.pi / 180));

      final jobs = <List<int>>[];
      for (var z = 12; z <= 16; z++) {
        final x1 = _lngToX(lng - dLng, z), x2 = _lngToX(lng + dLng, z);
        final y1 = _latToY(lat + dLat, z), y2 = _latToY(lat - dLat, z);
        for (var x = x1; x <= x2; x++) {
          for (var y = y1; y <= y2; y++) {
            jobs.add([z, x, y]);
          }
        }
      }

      var ok = 0, failed = 0;
      // 4 downloads ao mesmo tempo
      for (var i = 0; i < jobs.length; i += 4) {
        final batch = jobs.skip(i).take(4);
        final results = await Future.wait(
          batch.map((j) async {
            try {
              await load(j[0], j[1], j[2], _url(j[0], j[1], j[2]));
              return true;
            } catch (_) {
              return false;
            }
          }),
        );
        ok += results.where((r) => r).length;
        failed += results.where((r) => !r).length;
        // Sem internet: para e tenta mais tarde
        if (ok == 0 && failed >= 8) break;
      }

      if (failed == 0) {
        _prefetchLat = lat;
        _prefetchLng = lng;
      }
      debugPrint('Mapa offline: $ok tiles salvos, $failed falharam');
    } finally {
      _prefetching = false;
    }
  }

  static int _lngToX(double lng, int z) =>
      ((lng + 180) / 360 * (1 << z)).floor();

  static int _latToY(double lat, int z) {
    final r = lat * math.pi / 180;
    return ((1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) /
            2 *
            (1 << z))
        .floor();
  }
}

/// TileProvider do flutter_map que usa o [TileCache].
class CachedTileProvider extends TileProvider {
  CachedTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return _CachedTileImage(
      coordinates.z,
      coordinates.x,
      coordinates.y,
      getTileUrl(coordinates, options),
    );
  }
}

@immutable
class _CachedTileImage extends ImageProvider<_CachedTileImage> {
  final int z, x, y;
  final String url;

  const _CachedTileImage(this.z, this.x, this.y, this.url);

  @override
  Future<_CachedTileImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _CachedTileImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await TileCache.instance.load(z, x, y, url);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      other is _CachedTileImage && other.z == z && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(z, x, y);
}
