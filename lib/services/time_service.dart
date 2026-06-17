import 'package:ntp/ntp.dart';

class TimeService {
  static Duration _ntpOffset = Duration.zero;

  /// Fetches the offset between local device time and NTP time once at startup
  static Future<void> initialize() async {
    try {
      final DateTime ntpTime = await NTP.now(lookUpAddress: 'time.google.com').timeout(const Duration(seconds: 3));
      final DateTime localTime = DateTime.now();
      _ntpOffset = ntpTime.difference(localTime);
    } catch (e) {
      // Fallback to zero offset if network fails
      _ntpOffset = Duration.zero;
    }
  }

  /// Returns the verified time instantly by applying the cached offset
  static DateTime getVerifiedTime() {
    return DateTime.now().add(_ntpOffset);
  }
}
