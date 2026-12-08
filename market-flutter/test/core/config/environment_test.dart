import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/core/config/environment.dart';

void main() {
  group('Environment.problemaDeConfiguracion', () {
    test('en debug/profile cualquier URL sirve', () {
      expect(
        Environment.problemaDeConfiguracion(
          esRelease: false,
          url: 'http://localhost:8080',
        ),
        isNull,
      );
    });

    test('en release exige https', () {
      expect(
        Environment.problemaDeConfiguracion(
          esRelease: true,
          url: 'http://localhost:8080',
        ),
        contains('API_BASE_URL'),
      );
      expect(
        Environment.problemaDeConfiguracion(
          esRelease: true,
          url: 'https://inven365.com.gt',
        ),
        isNull,
      );
    });
  });
}
