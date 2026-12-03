import 'package:flutter_test/flutter_test.dart';
import 'package:mobilebatik/services/fcm_service.dart';

void main() {
  group('FcmService.routeForPayload', () {
    test('order_status payload resolves to /pesanan', () {
      const payload =
          '{"order_id":"12","order_code":"ORD-20261203-ABC123",'
          '"status":"Dikirim","type":"order_status"}';
      expect(FcmService.routeForPayload(payload), '/pesanan');
    });

    test('payload with order_code but no type resolves to /pesanan', () {
      const payload = '{"order_code":"ORD-20261203-XYZ789"}';
      expect(FcmService.routeForPayload(payload), '/pesanan');
    });

    test('empty or null payload resolves to null', () {
      expect(FcmService.routeForPayload(null), isNull);
      expect(FcmService.routeForPayload(''), isNull);
    });

    test('invalid JSON resolves to null', () {
      expect(FcmService.routeForPayload('not-json'), isNull);
      expect(FcmService.routeForPayload('[1,2,3]'), isNull);
    });

    test('unrelated payload resolves to null (no navigation)', () {
      const payload = '{"type":"promo","campaign_id":"9"}';
      expect(FcmService.routeForPayload(payload), isNull);
    });
  });

  group('FcmService.routeForData', () {
    test('order_status map resolves to /pesanan', () {
      expect(
        FcmService.routeForData({'type': 'order_status', 'order_code': 'X'}),
        '/pesanan',
      );
    });

    test('empty map resolves to null', () {
      expect(FcmService.routeForData({}), isNull);
    });
  });
}
