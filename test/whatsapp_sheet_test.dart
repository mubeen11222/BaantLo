import 'package:flutter_test/flutter_test.dart';
import 'package:baantlo/widgets/whatsapp_sheet.dart';

void main() {
  group('WhatsApp URL helpers', () {
    test('sanitizeWhatsAppNumber strips formatting and normalizes leading 0', () {
      expect(sanitizeWhatsAppNumber('+92 300 0000000'), '923000000000');
      expect(sanitizeWhatsAppNumber('+92-321-984-5120'), '923219845120');
      expect(sanitizeWhatsAppNumber('0300-1234567'), '923001234567');
      expect(sanitizeWhatsAppNumber('0301 7765432'), '923017765432');
    });

    test('buildWhatsAppUri produces universal wa.me URL with encoded title', () {
      final uri = buildWhatsAppUri(
        phone: '+92 300 5128940',
        itemTitle: 'Bosch 18V Cordless Drill & Charger',
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/923005128940');
      expect(
        uri.toString(),
        contains('https://wa.me/923005128940?text='),
      );
      expect(
        uri.queryParameters['text'],
        contains('Bosch 18V Cordless Drill & Charger'),
      );
    });
  });
}
