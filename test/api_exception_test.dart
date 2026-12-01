import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:texol_mobile_crm/core/network/api_exception.dart';

void main() {
  group('ApiException.fromDioError', () {
    test('extracts DRF message, detail, and field errors map', () {
      final req = RequestOptions(path: '/api/test/');

      final msgErr = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 400,
          data: {'success': false, 'message': 'Invalid credentials'},
        ),
        type: DioExceptionType.badResponse,
      );
      expect(ApiException.fromDioError(msgErr).message, 'Invalid credentials');
      expect(ApiException.fromDioError(msgErr).statusCode, 400);

      final detailErr = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 401,
          data: {'detail': 'Token expired'},
        ),
        type: DioExceptionType.badResponse,
      );
      expect(ApiException.fromDioError(detailErr).message, 'Token expired');

      final mapErr = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 422,
          data: {
            'errors': {
              'email': ['This field is required.'],
            },
          },
        ),
        type: DioExceptionType.badResponse,
      );
      expect(
        ApiException.fromDioError(mapErr).message,
        'email: This field is required.',
      );
    });

    test('handles timeouts and connection errors with human-readable messages', () {
      final req = RequestOptions(path: '/api/test/');

      final timeout = DioException(
        requestOptions: req,
        type: DioExceptionType.connectionTimeout,
      );
      expect(
        ApiException.fromDioError(timeout).message,
        contains('timed out'),
      );

      final connErr = DioException(
        requestOptions: req,
        type: DioExceptionType.connectionError,
      );
      expect(
        ApiException.fromDioError(connErr).message,
        contains('Unable to connect'),
      );
    });
  });
}
