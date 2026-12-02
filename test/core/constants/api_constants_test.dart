import 'package:flutter_test/flutter_test.dart';
import 'package:shoppro/core/constants/api_constants.dart';

void main() {
  test('uses the USB-reversed localhost API by default', () {
    expect(ApiConstants.baseUrl, 'http://127.0.0.1:8001/api/v1');
  });
}
