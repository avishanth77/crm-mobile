import 'package:flutter_test/flutter_test.dart';
import 'package:texol_mobile_crm/data/models/icp_model.dart';

void main() {
  group('ICPQualificationResult.fromJson', () {
    test('parses string decimal values such as "100.00"', () {
      final result = ICPQualificationResult.fromJson({
        'id': '42',
        'icp_status': 'QUALIFIED',
        'total_score': '80.00',
        'max_score': '80.00',
        'percentage': '100.00',
        'is_qualified': true,
        'stage_advanced': true,
        'previous_stage': 'New',
        'new_stage': 'Qualified',
      });

      expect(result.id, 42);
      expect(result.icpStatus, 'QUALIFIED');
      expect(result.totalScore, 80.0);
      expect(result.maxScore, 80.0);
      expect(result.percentage, 100.0);
      expect(result.isQualified, isTrue);
      expect(result.stageAdvanced, isTrue);
      expect(result.previousStage, 'New');
      expect(result.newStage, 'Qualified');
    });

    test('parses numeric values and defaults missing fields', () {
      final result = ICPQualificationResult.fromJson({
        'id': 7,
        'total_score': 35,
        'max_score': 50,
        'percentage': 70,
        'is_qualified': false,
      });

      expect(result.id, 7);
      expect(result.totalScore, 35);
      expect(result.maxScore, 50);
      expect(result.percentage, 70);
      expect(result.isQualified, isFalse);
    });
  });
}
