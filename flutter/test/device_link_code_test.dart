import 'package:filmcase/features/device_link/device_link_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extractDeviceCode reads the approve URL and a plain code', () {
    expect(extractDeviceCode('https://new.filmcase.ir/login/device?code=123456'), '123456');
    expect(extractDeviceCode('123456'), '123456');
    expect(extractDeviceCode('کد: ۶۵۴۳۲۱'), isNull);
    expect(extractDeviceCode('۶۵۴۳۲۱'), '654321');
    expect(extractDeviceCode('https://new.filmcase.ir/login/device?code=12345'), isNull);
  });
}
