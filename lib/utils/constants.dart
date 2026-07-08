import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF1565C0); // Premium Blue for Header
  static const Color accent = Color(0xFF0D47A1); // Deep Blue Accent
  static const Color gold = Color(0xFFFFB300); // Gold for warning/highlight
  static const Color background = Color(0xFFF5F7FB); // Light off-white
  static const Color surface = Color(0xFFFFFFFF); // White card surfaces
  static const Color textPrimary = Color(0xFF0A1931); // Dark Navy
  static const Color textSecondary = Color(0xFF5C6B73); // Slate Grey
  static const Color error = Color(0xFFD32F2F); // Light theme error red
  
  // Category specific pastel schemes
  static const Color cleaningBg = Color(0xFFEAF2FF);
  static const Color cleaningAccent = Color(0xFF1E6DEB);
  
  static const Color dieselBg = Color(0xFFE8F8EE);
  static const Color dieselAccent = Color(0xFF2B9B53);
  
  static const Color repairsBg = Color(0xFFFFF6E9);
  static const Color repairsAccent = Color(0xFFF28C0F);
}

class AppConstants {
  static const String appName = 'GPS Camera - GeoProof';
  static const String appBranding = 'GPS Camera - GeoProof';
  static const String companyName = 'GPS Camera - GeoProof';

  // App modes
  static const String modeSimple = 'simple';
  static const String modeFleet = 'fleet';

  // Categories (fleet mode only)
  static const String categoryCleaning = 'Vehicle Cleaning';
  static const String categoryDiesel = 'Diesel Bill';
  static const String categoryRepairs = 'Repairs';

  static const List<String> categories = [
    categoryCleaning,
    categoryDiesel,
    categoryRepairs,
  ];

  // SharedPreferences keys
  static const String prefsAppModeKey = 'app_mode';          // 'simple' or 'fleet'
  static const String prefsFleetUserNameKey = 'fleet_user_name'; // fleet: user name
  static const String prefsCompanyNameKey = 'company_name';  // fleet: company name
  static const String prefsUserNameKey = 'user_name';        // simple: user name (optional)
  static const String prefsUserCompanyKey = 'user_company';  // simple: company (optional)
  static const String prefsShowAuthenticitySealKey = 'show_authenticity_seal'; // bake subtle verified seal into photos

  static const String dbName = 'gpscam.db';
  static const String dbPhotosTable = 'photos';
}

class SupabaseConfig {
  static const String url = 'https://zysdzzvdjogfczrewwle.supabase.co';
  static const String anonKey = 'sb_publishable_0u9WS3J07bNBzw9QqMtppw_1yDBrjq6';
}
