import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../models/target_model.dart';

class TargetRepository {
  TargetRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<StaffTarget?> getCurrentTarget() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.targetsCurrent,
      );
      final raw = response.data;
      if (raw == null) return null;
      final data =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return StaffTarget.fromJson(data);
    } catch (_) {
      return null;
    }
  }
}
