import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

import 'dart:math';

/// Fetches ESRI World Imagery satellite tiles for a given GPS position and
/// composites a red teardrop pin exactly at the coordinate.
/// Raw tile is cached; pin is re-composited each call so it stays accurate.
class MapService {
  static Uint8List? _cachedRawTile;
  static double? _cachedLat;
  static double? _cachedLon;

  /// Returns PNG bytes: satellite tile + red pin at [lat]/[lon].
  /// Returns null if the network fetch fails.
  static Future<Uint8List?> getMapTile(double lat, double lon) async {
    if (_cachedRawTile != null && _cachedLat != null && _cachedLon != null) {
      final dist =
          Geolocator.distanceBetween(_cachedLat!, _cachedLon!, lat, lon);
      if (dist < 50) {
        return _compositePin(_cachedRawTile!, _cachedLat!, _cachedLon!);
      }
    }

    try {
      final response = await http.get(
        Uri.parse(_buildUrl(lat, lon)),
        headers: {
          'User-Agent': 'GeoProofGPSCamera/1.0 (logistics@srisrinivasa.in)'
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        _cachedRawTile = response.bodyBytes;
        _cachedLat = lat;
        _cachedLon = lon;
        return _compositePin(_cachedRawTile!, lat, lon);
      }
    } catch (e) {
      debugPrint('MapService: failed to fetch tile — $e');
    }
    return null;
  }

  /// Draws a red teardrop pin at the exact sub-pixel position of [lat]/[lon]
  /// within the tile. Falls back to the raw tile on any error.
  static Future<Uint8List?> _compositePin(
      Uint8List tileBytes, double lat, double lon) async {
    try {
      final codec = await ui.instantiateImageCodec(tileBytes);
      final frame = await codec.getNextFrame();
      final tileImage = frame.image;
      final double tileW = tileImage.width.toDouble();
      final double tileH = tileImage.height.toDouble();

      // Sub-pixel position of lat/lon within this tile
      const int z = 18;
      final double globalX = (lon + 180.0) / 360.0 * pow(2.0, z) * tileW;
      final double latRad = lat * pi / 180.0;
      final double globalY =
          (1.0 - log(tan(latRad) + 1.0 / cos(latRad)) / pi) /
              2.0 *
              pow(2.0, z) *
              tileH;
      final double localX = globalX - (globalX / tileW).floor() * tileW;
      final double localY = globalY - (globalY / tileH).floor() * tileH;

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder, Rect.fromLTWH(0, 0, tileW, tileH));

      // Satellite tile base
      canvas.drawImage(tileImage, Offset.zero, Paint());
      tileImage.dispose();
      codec.dispose();

      // ── Pin geometry ──────────────────────────────────────────────────────
      final double r  = tileW * 0.075; // circle radius
      final double cx = localX;
      final double cy = localY - r - r * 1.1; // circle centre above pin tip

      // Drop shadow
      canvas.drawCircle(
        Offset(cx + 1.5, cy + 1.5),
        r,
        Paint()
          ..color = Colors.black.withOpacity(0.35)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3),
      );

      // Red filled circle
      canvas.drawCircle(
          Offset(cx, cy), r, Paint()..color = const Color(0xFFE53935));

      // White border ring
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = tileW * 0.018,
      );

      // White inner dot
      canvas.drawCircle(
          Offset(cx, cy), r * 0.32, Paint()..color = Colors.white);

      // Teardrop stem — tip points to the exact GPS pixel
      canvas.drawPath(
        Path()
          ..moveTo(cx - r * 0.45, cy + r * 0.55)
          ..lineTo(cx + r * 0.45, cy + r * 0.55)
          ..lineTo(cx, localY)
          ..close(),
        Paint()..color = const Color(0xFFE53935),
      );

      // Render and encode to PNG
      final picture = recorder.endRecording();
      final composited =
          await picture.toImage(tileW.round(), tileH.round());
      picture.dispose();
      final byteData =
          await composited.toByteData(format: ui.ImageByteFormat.png);
      composited.dispose();

      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('MapService: pin composite failed — $e');
      return tileBytes; // fall back to raw satellite tile
    }
  }

  /// Clears the cached tile.
  static void clearCache() {
    _cachedRawTile = null;
    _cachedLat = null;
    _cachedLon = null;
  }

  static String _buildUrl(double lat, double lon) {
    // ESRI World Imagery — free satellite tiles, no API key required.
    // ESRI URL order is z/y/x (unlike OSM which uses z/x/y).
    const int z = 18;
    final int x = ((lon + 180.0) / 360.0 * pow(2.0, z)).floor();
    final double latRad = lat * pi / 180.0;
    final int y =
        ((1.0 - log(tan(latRad) + 1.0 / cos(latRad)) / pi) / 2.0 * pow(2.0, z))
            .floor();
    return 'https://server.arcgisonline.com/ArcGIS/rest/services/'
        'World_Imagery/MapServer/tile/$z/$y/$x';
  }
}
