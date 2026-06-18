import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import '../utils/constants.dart';

class VersionCheckService {
  /// Returns true if the current app version meets the minimum required version
  /// stored in Supabase. Fails open (returns true) if Supabase is unreachable,
  /// so users on airplane mode are not wrongly blocked.
  static Future<bool> isVersionAllowed() async {
    try {
      final uri = Uri.parse(
        '${SupabaseConfig.url}/rest/v1/app_config'
        '?key=eq.min_required_version&select=value&limit=1',
      );

      final response = await http.get(
        uri,
        headers: {
          'apikey': SupabaseConfig.anonKey,
          'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
        },
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return true;

      final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
      if (data.isEmpty) return true;

      final String minVersion = data[0]['value'] as String;
      final PackageInfo info = await PackageInfo.fromPlatform();
      final String currentVersion = info.version;

      return _meetsMinimum(currentVersion, minVersion);
    } catch (_) {
      // Network error, Supabase down, or timeout — fail open
      return true;
    }
  }

  /// Compares version strings semantically (major.minor.patch).
  /// Returns true if [current] >= [minimum].
  static bool _meetsMinimum(String current, String minimum) {
    List<int> parseVersion(String v) =>
        v.split('.').map((s) => int.tryParse(s) ?? 0).toList();

    final c = parseVersion(current);
    final m = parseVersion(minimum);

    for (int i = 0; i < 3; i++) {
      final cv = i < c.length ? c[i] : 0;
      final mv = i < m.length ? m[i] : 0;
      if (cv > mv) return true;
      if (cv < mv) return false;
    }
    return true; // equal versions are fine
  }
}
