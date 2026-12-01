import 'package:dio/dio.dart';

/// Unified API exception with human-readable error extraction for DRF responses.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  factory ApiException.fromDioError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      if (error.error is ApiException) {
        return error.error as ApiException;
      }

      final status = error.response?.statusCode;
      final data = error.response?.data;
      final extracted = _extractMessage(data);
      if (extracted != null && extracted.isNotEmpty) {
        return ApiException(extracted, statusCode: status);
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return ApiException(
            'Request timed out. Please check your internet connection.',
            statusCode: status,
          );
        case DioExceptionType.connectionError:
          return ApiException(
            'Cannot reach the CRM server. Please check your network or server URL.',
            statusCode: status,
          );
        default:
          final detail = error.message ?? error.error?.toString();
          if (detail != null && detail.contains('XMLHttpRequest')) {
            return ApiException(
              'Network or server error (CORS/connection blocked). The Render server may be waking up or returned an error. Please try again.',
              statusCode: status,
            );
          }
          return ApiException(
            detail ??
                (status != null
                    ? 'Server returned status $status.'
                    : 'Network error: could not complete request. Please try again.'),
            statusCode: status,
          );
      }
    }
    return ApiException(error.toString());
  }

  static String? _extractMessage(dynamic data) {
    if (data == null) return null;
    if (data is String && data.trim().isNotEmpty) return data.trim();
    if (data is Map) {
      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        return data['message'] as String;
      }
      if (data['detail'] is String && (data['detail'] as String).isNotEmpty) {
        return data['detail'] as String;
      }
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        return errors.entries
            .map((e) =>
                '${e.key}: ${e.value is List ? (e.value as List).join(', ') : e.value}')
            .join('\n');
      }
      if (data.isNotEmpty) {
        final parts = <String>[];
        for (final entry in data.entries) {
          if (entry.key == 'success' || entry.key == 'status') continue;
          final val = entry.value;
          if (val is List) {
            parts.add('${entry.key}: ${val.join(', ')}');
          } else if (val is String && val.isNotEmpty) {
            parts.add(val);
          }
        }
        if (parts.isNotEmpty) return parts.join('\n');
      }
    }
    return null;
  }

  @override
  String toString() => message;
}
