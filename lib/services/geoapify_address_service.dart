import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../data/valencia_address_catalog.dart';

class GeoapifyAddressService {
  GeoapifyAddressService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<String>> fetchValenciaAddressSuggestions(String query) async {
    final normalizedQuery = query.trim();
    if (ApiConfig.geoapifyApiKey.isEmpty || normalizedQuery.length < 2) {
      return getValenciaAddressSuggestions(normalizedQuery, limit: 12);
    }

    final uri = Uri.parse(ApiConfig.geoapifyAutocompleteUrl).replace(
      queryParameters: {
        'text': '$normalizedQuery, Valencia City, Bukidnon, Philippines',
        'format': 'json',
        'filter': 'countrycode:ph',
        'bias': 'proximity:125.092,7.904',
        'limit': '10',
        'apiKey': ApiConfig.geoapifyApiKey,
      },
    );

    final List<String> apiSuggestions;
    try {
      final response = await _client.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return getValenciaAddressSuggestions(normalizedQuery, limit: 12);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return getValenciaAddressSuggestions(normalizedQuery, limit: 12);
      }

      final results = decoded['results'];
      if (results is! List) {
        return getValenciaAddressSuggestions(normalizedQuery, limit: 12);
      }

      apiSuggestions = results
          .whereType<Map<String, dynamic>>()
          .map(_formatAddress)
          .where((address) => address.isNotEmpty)
          .where(isAllowedValenciaAddress)
          .toList();
    } catch (_) {
      return getValenciaAddressSuggestions(normalizedQuery, limit: 12);
    }

    final localSuggestions = getValenciaAddressSuggestions(
      normalizedQuery,
      limit: 12,
    );

    return {...apiSuggestions, ...localSuggestions}.take(12).toList();
  }

  String _formatAddress(Map<String, dynamic> result) {
    final formatted = result['formatted']?.toString().trim();
    if (formatted != null && formatted.isNotEmpty) {
      return formatted;
    }

    return [
      result['address_line1'],
      result['address_line2'],
      result['city'],
      result['state'],
      result['country'],
    ].whereType<Object>().map((value) => value.toString().trim()).where(
          (value) => value.isNotEmpty,
        ).join(', ');
  }
}
