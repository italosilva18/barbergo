import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app/models/barber_model.dart';
import 'package:app/services/auth_service.dart';

class BarberService {
  final String baseUrl = 'http://localhost:8085/api';

  Future<Map<String, String>> _getHeaders() async {
    final token = await AuthService().getToken();
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  /// Get all barbers with optional filters
  Future<List<Barber>> getBarbers({
    String? specialty,
    bool? activeOnly,
    String? sortBy,
    int page = 1,
    int limit = 50,
  }) async {
    final headers = await _getHeaders();

    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };

    if (specialty != null && specialty.isNotEmpty) {
      queryParams['specialty'] = specialty;
    }
    if (activeOnly != null) {
      queryParams['active_only'] = activeOnly.toString();
    }
    if (sortBy != null && sortBy.isNotEmpty) {
      queryParams['sort_by'] = sortBy;
    }

    final uri = Uri.parse('$baseUrl/barbers').replace(queryParameters: queryParams);

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      // Handle both paginated and non-paginated responses
      final List<dynamic> barbersJson = responseData['data'] ?? responseData;
      return barbersJson.map((json) => Barber.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load barbers: ${response.body}');
    }
  }

  /// Get a single barber by ID
  Future<Barber> getBarber(int id) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/barbers/$id'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      return Barber.fromJson(responseData['data'] ?? responseData);
    } else {
      throw Exception('Failed to load barber: ${response.body}');
    }
  }

  /// Get barber availability for a specific date
  Future<BarberAvailability> getBarberAvailability(int barberId, DateTime date) async {
    final headers = await _getHeaders();
    final formattedDate = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final response = await http.get(
      Uri.parse('$baseUrl/barbers/$barberId/availability?date=$formattedDate'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      return BarberAvailability.fromJson({
        'barber_id': barberId,
        'date': formattedDate,
        ...responseData,
      });
    } else {
      throw Exception('Failed to load barber availability: ${response.body}');
    }
  }

  /// Get barber's work schedule
  Future<List<WorkSchedule>> getBarberSchedule(int barberId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/barbers/$barberId/schedule'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      final List<dynamic> schedulesJson = responseData['data'] ?? responseData;
      return schedulesJson.map((json) => WorkSchedule.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load barber schedule: ${response.body}');
    }
  }

  /// Create a new barber (admin only)
  Future<Barber> createBarber(Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/barbers'),
      headers: headers,
      body: jsonEncode(data),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final responseData = jsonDecode(response.body);
      return Barber.fromJson(responseData['data'] ?? responseData);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['error'] ?? 'Failed to create barber');
    }
  }

  /// Update an existing barber (admin only)
  Future<Barber> updateBarber(int id, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/barbers/$id'),
      headers: headers,
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      return Barber.fromJson(responseData['data'] ?? responseData);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['error'] ?? 'Failed to update barber');
    }
  }

  /// Update barber's work schedule (admin only)
  Future<List<WorkSchedule>> updateSchedule(int barberId, List<WorkSchedule> schedules) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/barbers/$barberId/schedule'),
      headers: headers,
      body: jsonEncode({
        'schedules': schedules.map((s) => s.toJson()).toList(),
      }),
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      final List<dynamic> schedulesJson = responseData['data'] ?? responseData;
      return schedulesJson.map((json) => WorkSchedule.fromJson(json)).toList();
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['error'] ?? 'Failed to update schedule');
    }
  }

  /// Delete a barber (admin only)
  Future<void> deleteBarber(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/barbers/$id'),
      headers: headers,
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      final error = jsonDecode(response.body);
      throw Exception(error['error'] ?? 'Failed to delete barber');
    }
  }

  /// Toggle barber active status (admin only)
  Future<Barber> toggleBarberStatus(int id, bool isActive) async {
    return updateBarber(id, {'is_active': isActive});
  }

  /// Get all unique specialties from barbers
  Future<List<String>> getAllSpecialties() async {
    final barbers = await getBarbers();
    final specialties = <String>{};
    for (final barber in barbers) {
      specialties.addAll(barber.specialties);
    }
    return specialties.toList()..sort();
  }

  /// Search barbers by name or specialty
  Future<List<Barber>> searchBarbers(String query) async {
    final barbers = await getBarbers();
    final lowerQuery = query.toLowerCase();
    return barbers.where((barber) {
      return barber.name.toLowerCase().contains(lowerQuery) ||
          barber.specialties.any((s) => s.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  /// Get top rated barbers
  Future<List<Barber>> getTopRatedBarbers({int limit = 5}) async {
    final barbers = await getBarbers(activeOnly: true, sortBy: 'rating');
    barbers.sort((a, b) => b.rating.compareTo(a.rating));
    return barbers.take(limit).toList();
  }
}
