import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;

class LocationService {
  /// Check permissions and get the current location
  static Future<Position?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      debugPrint('LocationService: failed to get position: $e');
      return null;
    }
  }

  /// Reverse geocode using OpenStreetMap Nominatim (primary, most accurate for India).
  /// Falls back to Android geocoder, then raw coords.
  static Future<String> getAddressFromPosition(Position pos) async {
    // 1. Try Nominatim first
    try {
      final address = await _getAddressFromNominatim(pos.latitude, pos.longitude);
      if (address != null && address.isNotEmpty) {
        debugPrint('LocationService: Nominatim address => $address');
        return address;
      }
    } catch (e) {
      debugPrint('LocationService: Nominatim failed: $e');
    }

    // 2. Fallback — Android/iOS system geocoder
    try {
      final address = await _getAddressFromSystemGeocoder(pos.latitude, pos.longitude);
      if (address != null && address.isNotEmpty) {
        debugPrint('LocationService: System geocoder address => $address');
        return address;
      }
    } catch (e) {
      debugPrint('LocationService: System geocoder failed: $e');
    }

    // 3. Last resort — show raw coordinates
    return '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
  }

  /// OpenStreetMap Nominatim reverse geocoding.
  /// Returns a human-readable address string or null on failure.
  static Future<String?> _getAddressFromNominatim(double lat, double lng) async {
    final uri = Uri.parse(
      'https://nominatim.openstreetmap.org/reverse'
      '?format=json'
      '&lat=$lat'
      '&lon=$lng'
      '&zoom=14'         // Zoom 14 = village/suburb level (most precise for rural India)
      '&addressdetails=1',
    );

    final response = await http.get(
      uri,
      headers: {
        // Nominatim requires a User-Agent identifying the app
        'User-Agent': 'SriSrinivasaGPSCamera/1.0 (logistics@srisrinivasa.in)',
        'Accept-Language': 'en', // Always get English names
      },
    ).timeout(const Duration(seconds: 6));

    if (response.statusCode != 200) return null;

    final Map<String, dynamic> data = json.decode(response.body);
    final address = data['address'] as Map<String, dynamic>?;
    if (address == null) return null;

    // Build address from most-specific → least-specific fields available
    final List<String> parts = [];

    // Sub-district / neighbourhood / village
    final village = address['village'] as String?;
    final suburb = address['suburb'] as String?;
    final neighbourhood = address['neighbourhood'] as String?;
    final hamlet = address['hamlet'] as String?;
    final town = address['town'] as String?;
    final city = address['city'] as String?;
    final cityDistrict = address['city_district'] as String?;
    final county = address['county'] as String?;       // Mandal / Taluk level
    final district = address['state_district'] as String?; // District
    final state = address['state'] as String?;

    // Priority: village > hamlet > suburb > neighbourhood > town > city
    final locality = village ?? hamlet ?? suburb ?? neighbourhood ?? town ?? cityDistrict ?? city;
    if (locality != null && locality.isNotEmpty) parts.add(locality);

    // Mandal / Taluk
    if (county != null && county.isNotEmpty && county != locality) parts.add(county);

    // District
    if (district != null && district.isNotEmpty && district != county) parts.add(district);

    // State
    if (state != null && state.isNotEmpty) parts.add(state);

    if (parts.isEmpty) {
      // Use the display_name as a last resort within this method
      final displayName = data['display_name'] as String?;
      if (displayName != null) {
        // Take only the first 3 comma-separated parts of display_name
        final segments = displayName.split(',').map((s) => s.trim()).toList();
        return segments.take(3).join(', ');
      }
      return null;
    }

    return parts.join(', ');
  }

  /// Android/iOS system geocoder (uses device OS + Google/Apple data).
  static Future<String?> _getAddressFromSystemGeocoder(double lat, double lng) async {
    final List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
    if (placemarks.isEmpty) return null;

    final Placemark place = placemarks[0];
    final List<String> addressParts = [];
    if (place.subLocality != null && place.subLocality!.isNotEmpty) addressParts.add(place.subLocality!);
    if (place.locality != null && place.locality!.isNotEmpty) addressParts.add(place.locality!);
    if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) addressParts.add(place.administrativeArea!);
    if (place.country != null && place.country!.isNotEmpty) addressParts.add(place.country!);

    return addressParts.isEmpty ? null : addressParts.join(', ');
  }

  /// Combined method to get both Location and Address
  static Future<Map<String, dynamic>?> getLocationWithAddress() async {
    final position = await getCurrentLocation();
    if (position == null) return null;

    final address = await getAddressFromPosition(position);
    return {
      'position': position,
      'address': address,
    };
  }

  /// Get formatted string of coordinates
  static String formatPosition(Position pos) {
    final String latDirection = pos.latitude >= 0 ? 'N' : 'S';
    final String lngDirection = pos.longitude >= 0 ? 'E' : 'W';
    return '${pos.latitude.abs().toStringAsFixed(4)}° $latDirection, ${pos.longitude.abs().toStringAsFixed(4)}° $lngDirection';
  }
}
