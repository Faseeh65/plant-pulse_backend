import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../config/api_config.dart';
import '../models/disease_result.dart';
import '../models/crop_summary.dart';

class ApiService {
  static const String baseUrl = ApiConfig.baseUrl;
  bool _hasLoggedSuccess = false;

  /// Singleton pattern
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  /// Verifies connectivity to the FastAPI server
  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(ApiConfig.healthUri())
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('FastAPI Health Check Failed: $e');
      return false;
    }
  }

  /// Fetches structured diagnosis data from FastAPI backend
  Future<DiseaseResult> fetchDiagnosisDetails(
    String diseaseId, {
    double acres = 1.0,
    String lang = 'en',
  }) async {
    try {
      http.Response? response;
      for (int i = 0; i < 2; i++) {
        try {
          response = await http
              .get(
                ApiConfig.treatmentUri(diseaseId, acres: acres),
                headers: {'Content-Type': 'application/json', 'lang': lang},
              )
              .timeout(const Duration(seconds: 30));
          break; // success
        } catch (e) {
          if (i == 1) rethrow;
          await Future.delayed(const Duration(seconds: 1));
        }
      }

      if (response != null && response.statusCode == 200) {
        if (!_hasLoggedSuccess) {
          _hasLoggedSuccess = true;
          debugPrint('Successfully connected to FastAPI at $baseUrl');
        }
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        return DiseaseResult.fromJson(decoded);
      } else {
        debugPrint('API Error: ${response?.statusCode} - ${response?.body}');
        throw Exception('API_ERROR_${response?.statusCode ?? 500}');
      }
    } catch (e) {
      debugPrint('FastAPI communication error: $e');
      if (e.toString().contains('Timeout') ||
          e.toString().contains('SocketException')) {
        throw Exception('CONNECTION_FAILED');
      }
      rethrow;
    }
  }

  /// Silently saves a completed scan to the cloud via the FastAPI backend.
  Future<bool> saveScanResult({
    required String userId,
    required String plantName,
    required String diseaseResult,
    required double confidenceScore,
  }) async {
    if (userId.isEmpty) return false;
    try {
      http.Response? response;
      for (int i = 0; i < 2; i++) {
        try {
          response = await http
              .post(
                ApiConfig.uri('/${ApiConfig.historyEndpoint}/save'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'user_id': userId,
                  'crop_name': plantName,
                  'disease_result': diseaseResult,
                  'confidence_score': confidenceScore,
                }),
              )
              .timeout(const Duration(seconds: 30));
          break;
        } catch (e) {
          if (i == 1) rethrow;
          await Future.delayed(const Duration(seconds: 1));
        }
      }

      return response != null && response.statusCode == 200;
    } catch (e) {
      debugPrint('saveScanResult failed: $e');
      return false;
    }
  }

  Future<List<dynamic>> getHistory(String userId) async {
    if (userId.isEmpty) return [];
    final uri = ApiConfig.historyUri(userId);
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final decoded =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        return decoded['scans'] ?? [];
      }
      return [];
    } catch (e) {
      debugPrint('getHistory failed: $e');
      return [];
    }
  }

  /// Fetches aggregated crop statistics for the authenticated user.
  Future<CropSummary> fetchCropSummary(String userId) async {
    if (userId.isEmpty) {
      return const CropSummary(
        totalScans: 0,
        healthyCount: 0,
        diseasedCount: 0,
        healthyPct: 0.0,
        diseasedPct: 0.0,
        topDiseases: [],
      );
    }

    final uri = ApiConfig.statsUri(userId);
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final decoded =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        return CropSummary.fromJson(decoded);
      }
      return const CropSummary(
        totalScans: 0,
        healthyCount: 0,
        diseasedCount: 0,
        healthyPct: 0.0,
        diseasedPct: 0.0,
        topDiseases: [],
      );
    } catch (e) {
      debugPrint('fetchCropSummary failed: $e');
      return const CropSummary(
        totalScans: 0,
        healthyCount: 0,
        diseasedCount: 0,
        healthyPct: 0.0,
        diseasedPct: 0.0,
        topDiseases: [],
      );
    }
  }

  /// Fetches all upcoming reminders for this user from the backend.
  Future<List<SprayReminder>> fetchActiveReminders(String userId) async {
    if (userId.isEmpty) return [];

    final uri = ApiConfig.remindersUri(userId: userId);
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final decoded =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final list = (decoded['reminders'] as List?) ?? [];
        return list
            .map((e) => SprayReminder.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('fetchActiveReminders failed: $e');
      return [];
    }
  }

  /// Schedules a new spray reminder via the backend.
  Future<String?> createReminder({
    required String userId,
    required String plantName,
    required String diseaseName,
    required String treatmentType,
    required DateTime scheduledTime,
  }) async {
    if (userId.isEmpty) return null;
    try {
      final response = await http
          .post(
            ApiConfig.remindersUri(),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': userId,
              'plant_name': plantName,
              'disease_name': diseaseName,
              'treatment_type': treatmentType,
              'scheduled_time': scheduledTime.toUtc().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return decoded['record_id'] as String?;
      }
      return null;
    } catch (e) {
      debugPrint('createReminder failed: $e');
      return null;
    }
  }

  /// Marks a reminder as completed.
  Future<bool> markReminderComplete(String reminderId, String userId) async {
    if (userId.isEmpty) return false;
    try {
      final response = await http
          .patch(
            ApiConfig.remindersUri(
              reminderId: reminderId,
              action: 'complete',
              userId: userId,
            ),
          )
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('markReminderComplete failed: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchUserProfile(String userId) async {
    if (userId.isEmpty) return null;
    final uri = ApiConfig.profileUri(userId);
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes))
            as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('fetchUserProfile failed: $e');
      return null;
    }
  }

  Future<bool> updateUserProfile({
    required String userId,
    String? fullName,
    String? phone,
    String? location,
  }) async {
    if (userId.isEmpty) return false;
    try {
      final response = await http
          .post(
            ApiConfig.profileSyncUri(),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': userId,
              'full_name': fullName ?? '',
              'phone': phone ?? '',
              'location': location ?? '',
            }),
          )
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('updateUserProfile failed: $e');
      return false;
    }
  }
}

class SprayReminder {
  final String id;
  final String plantName;
  final String diseaseName;
  final String treatmentType;
  final DateTime scheduledTime;
  final bool isCompleted;

  const SprayReminder({
    required this.id,
    required this.plantName,
    required this.diseaseName,
    required this.treatmentType,
    required this.scheduledTime,
    required this.isCompleted,
  });

  factory SprayReminder.fromJson(Map<String, dynamic> j) => SprayReminder(
    id: j['id'] as String,
    plantName: j['plant_name'] as String? ?? '',
    diseaseName: j['disease_name'] as String? ?? '',
    treatmentType: j['treatment_type'] as String? ?? '',
    scheduledTime: DateTime.parse(j['scheduled_time'] as String),
    isCompleted: j['is_completed'] as bool? ?? false,
  );

  int get notifId => id.hashCode.abs() % 2147483647;
}
