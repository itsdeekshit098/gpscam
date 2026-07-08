import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import '../utils/constants.dart';

Future<File> _encodeAndSaveJpg(Map<String, dynamic> params) async {
  final int width = params['width'];
  final int height = params['height'];
  final Uint8List bytes = params['bytes'];
  final String outputPath = params['outputPath'];

  final imgImage = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: bytes.buffer,
    numChannels: 4,
  );

  final List<int> jpgBytes = img.encodeJpg(imgImage, quality: 95);
  final File watermarkedFile = File(outputPath);
  await watermarkedFile.writeAsBytes(jpgBytes);
  return watermarkedFile;
}

class WatermarkService {
  /// Add watermark to the given image file using Flutter Canvas + dart:ui
  static Future<File> addWatermark({
    required File imageFile,
    required String userName,
    required String category,
    required String gpsCoordinates,
    required String address,
    required String companyName,
    required DateTime verifiedTime,
    bool isFleetMode = true,
    Uint8List? mapTileBytes,
    bool showAuthenticitySeal = true,
  }) async {
    // 1. Read original file bytes
    final Uint8List bytes = await imageFile.readAsBytes();

    // 2. Decode image metadata to get original size (fast)
    final ui.Codec metadataCodec = await ui.instantiateImageCodec(bytes);
    final ui.FrameInfo metadataFrame = await metadataCodec.getNextFrame();
    final ui.Image originalImage = metadataFrame.image;

    int targetWidth = originalImage.width;
    int targetHeight = originalImage.height;

    // Scale down to 2K max resolution to keep image quality ultra-sharp while maintaining speed
    const int maxDimension = 2560;
    if (targetWidth > maxDimension || targetHeight > maxDimension) {
      if (targetWidth > targetHeight) {
        targetHeight = (targetHeight * maxDimension / targetWidth).round();
        targetWidth = maxDimension;
      } else {
        targetWidth = (targetWidth * maxDimension / targetHeight).round();
        targetHeight = maxDimension;
      }
    }

    originalImage.dispose();
    metadataCodec.dispose();

    // 3. Decode at optimized resolution (fast, GPU-backed)
    final ui.Codec codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: targetWidth,
      targetHeight: targetHeight,
    );
    final ui.FrameInfo frameInfo = await codec.getNextFrame();
    final ui.Image uiImage = frameInfo.image;

    final int width = uiImage.width;
    final int height = uiImage.height;

    // 3. Set up PictureRecorder & Canvas
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    // Draw the original image onto the canvas
    canvas.drawImage(uiImage, ui.Offset.zero, Paint());

    // 4. Draw a semi-transparent black rectangle at the bottom.
    final double shortEdge = width < height ? width.toDouble() : height.toDouble();
    
    // Banner size proportional to the short edge so it's perfectly consistent in both orientations
    final double bannerWidth = shortEdge * 0.95;
    final double bannerHeight = shortEdge * 0.23; // Taller to comfortably fit all 5 lines of text
    
    final double bannerX = (width - bannerWidth) / 2.0; // Centered horizontally
    final double bannerY = height - bannerHeight - (shortEdge * 0.04); // Bottom offset

    final bannerPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bannerX, bannerY, bannerWidth, bannerHeight),
        const Radius.circular(20),
      ),
      bannerPaint,
    );

    // 5. Draw watermark content
    final double padding = bannerWidth * 0.03;
    final double mapSize = bannerHeight * 0.75;
    
    final double textStartX = mapTileBytes != null
        ? bannerX + padding + mapSize + (padding * 0.8)
        : bannerX + padding;
        
    double currentY = bannerY + padding;

    // Font sizes proportional to short edge so they never overflow the bannerHeight
    final double titleFontSize = shortEdge * 0.035;
    final double bodyFontSize = shortEdge * 0.025;
    final double smallFontSize = shortEdge * 0.022;
    final double lineGap = shortEdge * 0.005;

    // Colors
    const Color goldColor = Color(0xFFFFB300);
    const Color whiteColor = Colors.white;

    final double maxTextWidth = bannerWidth - (textStartX - bannerX) - padding;

    // Helper to draw shadow text
    void drawText(String text, double fontSize, Color color, FontWeight fontWeight) {
      final textPainterShadow = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: fontSize,
            color: Colors.black,
            fontWeight: fontWeight,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      textPainterShadow.layout(maxWidth: maxTextWidth);
      textPainterShadow.paint(canvas, Offset(textStartX + 2, currentY + 2));

      final textPainter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: fontSize,
            color: color,
            fontWeight: fontWeight,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      textPainter.layout(maxWidth: maxTextWidth);
      textPainter.paint(canvas, Offset(textStartX, currentY));
      currentY += textPainter.height + lineGap;
    }

    // Draw map tile thumbnail (if available)
    if (mapTileBytes != null) {
      try {
        final ui.Codec mapCodec = await ui.instantiateImageCodec(
          mapTileBytes,
          targetWidth: mapSize.round(),
          targetHeight: mapSize.round(),
        );
        final ui.FrameInfo mapFrame = await mapCodec.getNextFrame();
        final ui.Image mapImage = mapFrame.image;

        final double mapY = bannerY + (bannerHeight - mapSize) / 2.0;
        final mapRect = Rect.fromLTWH(bannerX + padding, mapY, mapSize, mapSize);
        final mapDstRect = Rect.fromLTWH(bannerX + padding, mapY, mapSize, mapSize);

        // Rounded clip for map
        final rrect = RRect.fromRectAndRadius(mapRect, const Radius.circular(8));
        canvas.save();
        canvas.clipRRect(rrect);
        canvas.drawImageRect(
          mapImage,
          Rect.fromLTWH(0, 0, mapImage.width.toDouble(), mapImage.height.toDouble()),
          mapDstRect,
          Paint(),
        );
        canvas.restore();
        mapImage.dispose();
        mapCodec.dispose();
      } catch (e) {
        debugPrint('WatermarkService: failed to draw map tile — $e');
      }
    }

    // Draw watermark text lines based on mode
    if (isFleetMode) {
      final displayCompany = companyName.isNotEmpty ? companyName : AppConstants.appBranding;
      drawText(displayCompany, titleFontSize, goldColor, FontWeight.bold);
      drawText('Category: $category | Name: $userName', bodyFontSize, whiteColor, FontWeight.normal);
    } else {
      final hasName = userName.isNotEmpty;
      final hasCompany = companyName.isNotEmpty;
      String headerLine;
      if (hasName && hasCompany) {
        headerLine = '$userName · $companyName';
      } else if (hasName) {
        headerLine = userName;
      } else if (hasCompany) {
        headerLine = companyName;
      } else {
        headerLine = AppConstants.appBranding;
      }
      drawText(headerLine, titleFontSize, goldColor, FontWeight.bold);
    }

    // Address, GPS, Time — common to both modes
    drawText('📍 $address', bodyFontSize, whiteColor, FontWeight.normal);
    final timeStr = DateFormat('dd-MMM-yyyy hh:mm a').format(verifiedTime);
    drawText('🌐 $gpsCoordinates', smallFontSize, whiteColor, FontWeight.normal);
    drawText('📅 $timeStr', smallFontSize, whiteColor, FontWeight.normal);
    
    if (!isFleetMode) {
      drawText('GPS Camera - GeoProof', smallFontSize, whiteColor.withValues(alpha: 0.5), FontWeight.normal);
    }

    // 5b. Subtle authenticity seal — a faint checkmark badge in the bottom-right
    // corner of the photo, independent of the banner, so it bakes into every
    // capture as a low-key "this came from GeoProof" mark.
    if (showAuthenticitySeal) {
      final double sealRadius = shortEdge * 0.045;
      final double sealMargin = shortEdge * 0.035;
      final Offset sealCenter = Offset(
        width - sealRadius - sealMargin,
        height - sealRadius - sealMargin,
      );

      final sealPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(sealCenter, sealRadius, sealPaint);

      final sealIconPainter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(Icons.verified.codePoint),
          style: TextStyle(
            fontSize: sealRadius,
            fontFamily: Icons.verified.fontFamily,
            package: Icons.verified.fontPackage,
            color: Colors.white.withValues(alpha: 0.55),
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      sealIconPainter.layout();
      sealIconPainter.paint(
        canvas,
        sealCenter - Offset(sealIconPainter.width / 2, sealIconPainter.height / 2),
      );
    }

    // 6. Convert recorder to ui.Image
    final ui.Picture picture = recorder.endRecording();
    final ui.Image watermarkedUiImage = await picture.toImage(width, height);

    // Clean up original image
    uiImage.dispose();
    picture.dispose();

    // 7. Get raw RGBA bytes of the watermarked image
    final ByteData? byteData = await watermarkedUiImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    watermarkedUiImage.dispose();

    if (byteData == null) {
      throw Exception('Failed to get raw bytes from watermarked image');
    }

    // 8. Convert raw RGBA to JPG bytes using the image package in a background isolate
    final String baseDir = imageFile.parent.path;
    final String fileName = imageFile.uri.pathSegments.last;
    final String newPath = '$baseDir/watermarked_$fileName';

    final watermarkedFile = await compute(_encodeAndSaveJpg, {
      'width': width,
      'height': height,
      'bytes': byteData.buffer.asUint8List(),
      'outputPath': newPath,
    });

    // Clean up original temporary capture file to save space
    try {
      if (await imageFile.exists()) {
        await imageFile.delete();
      }
    } catch (e) {
      debugPrint('Failed to delete temp file: $e');
    }

    return watermarkedFile;
  }
}
