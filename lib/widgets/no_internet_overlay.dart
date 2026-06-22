import 'package:flutter/material.dart';
import 'package:app_settings/app_settings.dart';

class NoInternetOverlay extends StatelessWidget {
  final VoidCallback onRetry;

  const NoInternetOverlay({Key? key, required this.onRetry}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isSmall = screenHeight < 660;

    return Container(
      color: Colors.black.withOpacity(0.9),
      width: double.infinity,
      height: double.infinity,
      child: Material(
        type: MaterialType.transparency,
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: isSmall ? 24.0 : 48.0,
              ),
              child: Container(
                padding: EdgeInsets.all(isSmall ? 20.0 : 24.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24.0),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icon Stack
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: isSmall ? 64 : 80,
                          height: isSmall ? 64 : 80,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEFF4FF),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.wifi_off_rounded,
                            size: isSmall ? 32 : 40,
                            color: const Color(0xFF1E6DEB),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: isSmall ? 24 : 28,
                            height: isSmall ? 24 : 28,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFB300),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.priority_high_rounded,
                              size: isSmall ? 16 : 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isSmall ? 16 : 24),
                    // Title
                    Text(
                      'No Internet Connection',
                      style: TextStyle(
                        color: const Color(0xFF0A1931),
                        fontSize: isSmall ? 20.0 : 22.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isSmall ? 8 : 12),
                    // Subtitle
                    Text(
                      'Internet connection is required for\nGPS verification and tamper-proof\ntimestamps.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF5C6B73),
                        fontSize: isSmall ? 13.0 : 15.0,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: isSmall ? 16 : 24),
                    // Info Box
                    Container(
                      padding: EdgeInsets.all(isSmall ? 12.0 : 16.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF4FF),
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8.0),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFD6E4FF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.wifi,
                                  color: Color(0xFF1E6DEB),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Turn on Wi-Fi or mobile data\nto continue.',
                                  style: TextStyle(
                                    color: const Color(0xFF5C6B73),
                                    fontSize: isSmall ? 13.0 : 14.0,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isSmall ? 12 : 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8.0),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFD6E4FF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.location_on,
                                  color: Color(0xFF1E6DEB),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'This helps us verify location\nand secure your data.',
                                  style: TextStyle(
                                    color: const Color(0xFF5C6B73),
                                    fontSize: isSmall ? 13.0 : 14.0,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isSmall ? 16 : 24),
                    // Action Buttons
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          AppSettings.openAppSettings(
                            type: AppSettingsType.wifi,
                          );
                        },
                        icon: const Icon(Icons.wifi),
                        label: const Text('Turn On Internet'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E6DEB),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(
                            vertical: isSmall ? 14 : 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: isSmall ? 8 : 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.sync),
                        label: const Text('Retry'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1E6DEB),
                          side: const BorderSide(
                            color: Color(0xFF1E6DEB),
                            width: 1.5,
                          ),
                          padding: EdgeInsets.symmetric(
                            vertical: isSmall ? 14 : 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
