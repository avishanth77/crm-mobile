import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../models/followup_model.dart';

class FollowupRepository {
  FollowupRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  List<dynamic> _extractList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      if (raw['results'] is List) return raw['results'] as List;
      if (raw['data'] is List) return raw['data'] as List;
    }
    return const [];
  }

  Future<List<Followup>> getFollowUps({Map<String, dynamic>? params}) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.followUps,
        queryParameters: params,
      );
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(Followup.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<Followup>> getToday() async {
    try {
      final response = await _dio.get<dynamic>(ApiConstants.followUpsToday);
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(Followup.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<Followup>> getOverdue() async {
    try {
      final response = await _dio.get<dynamic>(ApiConstants.followUpsOverdue);
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(Followup.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Followup> createFollowUp({
    required int leadId,
    required String followUpAt,
    String followupType = 'CALL',
    String priority = 'MEDIUM',
    String? purpose,
    String? notes,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.followUps,
        data: {
          'lead': leadId,
          'follow_up_at': followUpAt,
          'scheduled_date': followUpAt,
          'followup_type': followupType,
          'priority': priority,
          'purpose': purpose ?? (followupType == 'CALL' ? 'Phone Call' : followupType),
          if (notes != null) 'notes': notes,
        },
      );
      return Followup.fromJson(response.data ?? const {});
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> completeFollowUp(
    int id, {
    String? outcome,
    String? outcomeNotes,
    String status = 'COMPLETED',
  }) async {
    try {
      final text = outcome ?? outcomeNotes ?? 'Completed';
      await _dio.post<void>(
        ApiConstants.followUpComplete(id),
        data: {
          'outcome': text,
          'outcome_notes': text,
          'status': status,
        },
      );
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
