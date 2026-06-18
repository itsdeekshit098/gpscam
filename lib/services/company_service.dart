import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class CompanyService {
  /// Fetches a list of company names from Supabase.
  /// Fails open (returns an empty list) if Supabase is unreachable,
  /// allowing users to type their own company name without being blocked.
  static Future<List<String>> fetchCompanies() async {
    try {
      final uri = Uri.parse(
        '${SupabaseConfig.url}/rest/v1/companies?select=company_name',
      );

      final response = await http.get(
        uri,
        headers: {
          'apikey': SupabaseConfig.anonKey,
          'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
        },
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) {
        return [];
      }

      final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
      final List<String> companies = data
          .map((item) => item['company_name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();

      return companies;
    } catch (_) {
      // Network error, Supabase down, or timeout
      return [];
    }
  }
}
