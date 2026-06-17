import 'package:permission_handler/permission_handler.dart';

class AppPermissions {
  /// Request required permissions (Camera, Location, Storage)
  static Future<bool> requestAllPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.location,
      Permission.storage,
      // For Android 13+
      Permission.photos,
    ].request();

    bool locationGranted = statuses[Permission.location] == PermissionStatus.granted || statuses[Permission.location] == PermissionStatus.limited;
    bool cameraGranted = statuses[Permission.camera] == PermissionStatus.granted;
    
    // Both camera and location are critical for this app
    return locationGranted && cameraGranted;
  }
}
