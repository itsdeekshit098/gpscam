import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import 'camera_screen.dart';
import 'gallery_screen.dart';
import 'settings_screen.dart';
import '../widgets/no_internet_overlay.dart';
import '../services/connectivity_service.dart';

/// The home screen for Simple GPS Mode.
/// The camera IS the home — no category selection, no home screen.
class SimpleCameraScaffold extends StatefulWidget {
  const SimpleCameraScaffold({Key? key}) : super(key: key);

  @override
  State<SimpleCameraScaffold> createState() => _SimpleCameraScaffoldState();
}

class _SimpleCameraScaffoldState extends State<SimpleCameraScaffold> {
  String _userName = '';
  String _userCompany = '';

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.prefsUserNameKey) ?? '';
    final company = prefs.getString(AppConstants.prefsUserCompanyKey) ?? '';
    setState(() {
      // '__skipped__' sentinel means user skipped — treat as empty
      _userName = (raw == '__skipped__') ? '' : raw;
      _userCompany = company;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityService().isConnected,
      builder: (context, isConnected, child) {
        return Stack(
          children: [
            // Camera is the entire screen for simple mode
            CameraScreen(
              category: '', // No category in simple mode
              driverName: _userName,
              companyName: _userCompany,
              isFleetMode: false,
              onOpenGallery: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GalleryScreen()),
                );
              },
              onOpenSettings: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ).then((_) => _loadUserInfo()); // Reload name if changed in settings
              },
            ),
            if (!isConnected)
              NoInternetOverlay(
                onRetry: () => ConnectivityService().checkInitialConnection(),
              ),
          ],
        );
      },
    );
  }
}
