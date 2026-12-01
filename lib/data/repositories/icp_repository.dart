import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../models/icp_model.dart';

class IcpRepository {
  IcpRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<ICPLeadData> getLeadIcp(int leadId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.leadIcp(leadId),
      );
      final raw = response.data ?? const {};
      final data =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return ICPLeadData.fromJson(data);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<ICPQualificationResult> submitQualification({
    required int leadId,
    required List<Map<String, dynamic>> answers,
    int? productId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.leadIcpQualify(leadId),
        data: {
          'answers': answers,
          'product_id': productId,
        },
      );
      final raw = response.data ?? const {};
      final data =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return ICPQualificationResult.fromJson(data);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
