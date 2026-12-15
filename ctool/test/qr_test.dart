import 'package:ctool/features/qr/qr_content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('links show the real host, even behind a misleading name', () {
    final c = QrContent.parse('https://bank.co.id@jahat.example/masuk');
    expect(c.kind, QrKind.url);
    expect(c.title, 'jahat.example');
    expect(QrContent.parse('www.unper.ac.id').link, 'https://www.unper.ac.id');
    expect(QrContent.parse('javascript:alert(1)').link, isNull);
    expect(QrContent.parse('intent://x#Intent;end').link, isNull);
  });

  test('Wi-Fi survives odd characters both ways', () {
    final code = QrContent.makeWifi('Kantor; Lt 2', r'r4h:as\ia"')!;
    final c = QrContent.parse(code);
    expect((c.kind, c.title, c.secret), (QrKind.wifi, 'Kantor; Lt 2', r'r4h:as\ia"'));
    expect(QrContent.parse(QrContent.makeWifi('Gratis', '')!).secret, isNull);
    expect(QrContent.makeWifi(' ', 'x'), isNull);
  });

  test('WhatsApp numbers get the country code', () {
    expect(QrContent.makeWhatsapp('0812-3456-7890', 'Halo, mau pesan'), 'https://wa.me/6281234567890?text=Halo%2C%20mau%20pesan');
    expect(QrContent.makeWhatsapp('+62 812 3456 7890', ''), 'https://wa.me/6281234567890');
    expect(QrContent.makeWhatsapp('123', ''), isNull);
    final c = QrContent.parse('https://wa.me/6281234567890?text=Halo%20kak');
    expect((c.kind, c.title, c.detail), (QrKind.whatsapp, '+6281234567890', 'Halo kak'));
  });

  test('contacts round trip', () {
    final c = QrContent.parse(QrContent.makeContact('Rina, S.Kom', '0812 1111 2222', 'rina@contoh.id')!);
    expect(c.kind, QrKind.contact);
    expect(c.link, 'tel:081211112222');
    expect(c.detail, '0812 1111 2222\nrina@contoh.id');
    expect(QrContent.parse('MECARD:N:Budi;TEL:0813000111;;').title, 'Budi');
  });

  test('QRIS shows who gets the money and never offers to open it', () {
    const qris = '00020101021126100006ID.TES5204541153033605802ID5912WARUNG MAKAN6007BANDUNG6304ABCD';
    final c = QrContent.parse(qris);
    expect((c.kind, c.title, c.detail, c.link), (QrKind.qris, 'WARUNG MAKAN', 'BANDUNG', null));
  });

  test('anything else is text, and products are told apart', () {
    expect(QrContent.parse('halo dunia').kind, QrKind.text);
    expect(QrContent.parse('8991234567890', format: 'EAN_13').kind, QrKind.product);
    expect(QrContent.makeLink('contoh.id/daftar'), 'https://contoh.id/daftar');
    expect(QrContent.makeLink('bukan tautan'), isNull);
  });
}
