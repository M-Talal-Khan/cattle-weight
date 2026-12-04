import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:cattleweight/main.dart';
import 'package:cattleweight/models/prediction.dart';
import 'package:cattleweight/state/app_state.dart';

void main() {
  test('PredictionResult.fromJson parses backend payload', () {
    final json = <String, dynamic>{
      'measurement_id': 1,
      'animal_id': 2,
      'weight_kg': 268.4,
      'sticker': {'found': true, 'radius_px': 30.0, 'scale_factor': 4.55},
      'measurements_cm': {
        'heart_girth': 148.2,
        'body_length': 128.5,
        'withers_height': 112.0,
        'hip_height': 115.3,
      },
      'overlay_png_base64': '',
      'timing_ms': {'sticker': 10, 'segmentation': 20},
      'model_version': 'lasso_b3_v1',
    };

    final parsed = PredictionResult.fromJson(json);
    expect(parsed.weightKg, 268.4);
    expect(parsed.sticker.found, isTrue);
    expect(parsed.measurementsCm.heartGirth, 148.2);
    expect(parsed.modelVersion, 'lasso_b3_v1');
  });

  testWidgets('CattleWeightApp renders navigation tabs', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const CattleWeightApp(),
      ),
    );
    expect(find.text('CattleWeight'), findsOneWidget);
    expect(find.text('Capture'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
