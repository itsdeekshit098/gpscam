import 'dart:io';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../utils/constants.dart';

class StorageService {
  /// Save image only to permanent documents directory (fast, local app storage)
  static Future<String?> saveImageLocally(File imageFile, String category, String driverName) async {
    try {
      // 1. Copy the file to the app's permanent Documents directory
      final Directory docDir = await getApplicationDocumentsDirectory();
      
      // Create a subfolder for photos if it doesn't exist
      final String photosDirPath = p.join(docDir.path, 'photos');
      final Directory photosDir = Directory(photosDirPath);
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }

      // Generate a unique permanent file name
      final String fileName = p.basename(imageFile.path);
      final String permanentPath = p.join(photosDirPath, fileName);
      
      // Copy the file
      final File permanentFile = await imageFile.copy(permanentPath);

      // Clean up the temporary watermarked file
      try {
        if (await imageFile.exists()) {
          await imageFile.delete();
        }
      } catch (e) {
        // Log/ignore temp deletion failure
      }

      return permanentFile.path;
    } catch (e) {
      return null;
    }
  }

  /// Export / Download an existing file to the phone's native gallery on-demand
  static Future<bool> saveToNativeGallery(String filePath) async {
    try {
      final albumName = AppConstants.appName.replaceAll(' ', '');
      await Gal.putImage(
        filePath,
        album: albumName,
      );
      return true;
    } catch (e) {
      return false;
    }
  }
}
