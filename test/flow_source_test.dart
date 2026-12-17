import 'package:flood_ai/features/flow/models/flow.dart';
import 'package:flood_ai/features/flow/views/widgets/flow_format.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/flow_fixtures.dart';

FlowForecast forecast({
  String source = 'OPEN_METEO_GLOFAS',
  List<Object?> limitations = const [],
  Object? qualityLimitations,
}) => FlowForecast.fromJson({
  ...flowForecastJson(),
  'source': source,
  'limitations': limitations,
  'dataQuality': {
    'status': 'VALID',
    'isStale': false,
    if (qualityLimitations != null) 'limitations': qualityLimitations,
  },
});

void main() {
  group('flowSourceLabel', () {
    test('names the known sources', () {
      expect(flowSourceLabel('OPEN_METEO_GLOFAS'), 'GloFAS qua Open-Meteo');
      expect(flowSourceLabel('OPEN_METEO'), 'GloFAS qua Open-Meteo');
      expect(flowSourceLabel('LISFLOOD_LOCAL'), contains('LISFLOOD'));
      expect(flowSourceLabel('LISFLOOD_LOCAL'), isNot(contains('GloFAS qua')));
    });

    test('keeps an unknown source as is instead of assuming GloFAS', () {
      expect(flowSourceLabel('SOME_NEW_SOURCE'), 'SOME_NEW_SOURCE');
      expect(flowSourceLabel(''), '');
    });
  });

  group('flowLocalLimitations', () {
    test('shows nothing for the default engine', () {
      expect(flowLocalLimitations(forecast()), isEmpty);
      expect(
        flowLocalLimitations(
          forecast(
            limitations: [
              'NO_VALIDATED_WATER_LEVEL_OR_OFFICIAL_ALERT',
              'MODEL_GRID_REFERENCE',
            ],
          ),
        ),
        isEmpty,
        reason: 'Các mã giới hạn khác đã có chữ cố định trên màn hình.',
      );
    });

    test('translates the local engine limitations in order', () {
      final notes = flowLocalLimitations(
        forecast(
          source: 'LISFLOOD_LOCAL',
          limitations: [
            'MODEL_GRID_REFERENCE',
            'LISFLOOD_LOCAL_RUN',
            'RAINFALL_FORCING_OPEN_METEO_FORECAST',
            'LISFLOOD_NOT_LOCALLY_CALIBRATED',
          ],
        ),
      );
      expect(notes, hasLength(3));
      expect(notes.first, contains('LISFLOOD'));
      expect(notes[1], contains('Open-Meteo'));
      expect(notes.last, contains('Chưa hiệu chỉnh'));
    });

    test('does not repeat a code that appears in both lists', () {
      final notes = flowLocalLimitations(
        forecast(
          limitations: ['LISFLOOD_LOCAL_RUN'],
          qualityLimitations: ['LISFLOOD_LOCAL_RUN', 'ENSEMBLE_INCOMPLETE'],
        ),
      );
      expect(notes, hasLength(1));
    });

    test('reads limitations that only appear under dataQuality', () {
      final notes = flowLocalLimitations(
        forecast(qualityLimitations: ['LISFLOOD_NOT_LOCALLY_CALIBRATED']),
      );
      expect(notes, hasLength(1));
    });

    test('ignores non-string and unknown entries instead of throwing', () {
      final notes = flowLocalLimitations(
        forecast(
          limitations: ['UNKNOWN_CODE'],
          qualityLimitations: [1, null, 'LISFLOOD_LOCAL_RUN'],
        ),
      );
      expect(notes, hasLength(1));
    });
  });
}
