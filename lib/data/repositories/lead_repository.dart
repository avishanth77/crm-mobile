import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../models/lead_model.dart';
import '../models/user_model.dart';

class LeadRepository {
  LeadRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  List<dynamic> _extractList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      if (raw['results'] is List) return raw['results'] as List;
      if (raw['data'] is List) return raw['data'] as List;
      if (raw['data'] is Map && (raw['data'] as Map)['results'] is List) {
        return (raw['data'] as Map)['results'] as List;
      }
    }
    return const [];
  }

  Future<List<Lead>> getLeads({Map<String, dynamic>? params}) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.leads,
        queryParameters: params,
      );
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(Lead.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Lead> getLeadById(int id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.leadById(id),
      );
      final raw = response.data ?? const {};
      final payload =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return Lead.fromJson(payload);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Lead> createLead(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.leads,
        data: payload,
      );
      final raw = response.data ?? const {};
      final data =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return Lead.fromJson(data);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Lead> updateLead(int id, Map<String, dynamic> payload) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        ApiConstants.leadById(id),
        data: payload,
      );
      final raw = response.data ?? const {};
      final data =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return Lead.fromJson(data);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Lead> updateLeadStage(int leadId, int stageId) {
    return updateLead(leadId, {'stage': stageId});
  }

  Future<List<LeadStage>> getStages() async {
    try {
      final response = await _dio.get<dynamic>(ApiConstants.leadStages);
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(LeadStage.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<LeadSource>> getSources() async {
    try {
      final response = await _dio.get<dynamic>(ApiConstants.leadSources);
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(LeadSource.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<InternalComment>> getComments(int leadId) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.leadComments(leadId),
      );
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(InternalComment.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<InternalComment> addComment(int leadId, String content) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.leadComments(leadId),
        data: {'content': content},
      );
      final raw = response.data ?? const {};
      final data =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return InternalComment.fromJson(data);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> addNote(int leadId, String note, {String noteType = 'CALL'}) async {
    try {
      await _dio.post<void>(
        ApiConstants.leadNotes(leadId),
        data: {
          'note': note,
          'note_text': note,
          'note_type': noteType,
        },
      );
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<StageTasksResponse> getStageTasks(int leadId, {int? stageId}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.leadStageTasks(leadId),
        queryParameters: stageId != null ? {'stage': stageId} : null,
      );
      final raw = response.data ?? const {};
      final data =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return StageTasksResponse.fromJson(data);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> toggleStageTask(int taskId, {String outcomeNotes = ''}) async {
    try {
      await _dio.post<void>(
        ApiConstants.toggleStageTask(taskId),
        data: {'outcome_notes': outcomeNotes},
      );
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Lead> completeTasksAndAdvanceStage({
    required int leadId,
    required int targetStageId,
    List<int> pendingTaskIds = const [],
  }) async {
    try {
      for (final taskId in pendingTaskIds) {
        await toggleStageTask(
          taskId,
          outcomeNotes: 'Completed to advance lead stage',
        );
      }
      return await updateLeadStage(leadId, targetStageId);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> assignLead(int leadId, int assignedToId) async {
    try {
      await _dio.post<void>(
        ApiConstants.assignLead(leadId),
        data: {'assigned_to': assignedToId},
      );
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<AppUser>> getStaffUsers() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.users,
        queryParameters: {'is_active': true},
      );
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(AppUser.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
