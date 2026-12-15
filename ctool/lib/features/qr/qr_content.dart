/// What a scanned code means, and how to write one. Plain Dart, so it is easy to test.
enum QrKind { url, wifi, whatsapp, phone, email, contact, qris, product, text }

class QrContent {
  const QrContent(this.kind, this.raw, {this.title, this.detail, this.link, this.secret});

  final QrKind kind;
  final String raw;

  /// The part a person cares about: a host, a network, a shop.
  final String? title, detail;

  /// What "open" should launch, when there is something to launch.
  final String? link;

  /// A Wi-Fi password, for its own copy button.
  final String? secret;

  static QrContent parse(String raw, {String format = 'QR_CODE'}) {
    final text = raw.trim();
    final lower = text.toLowerCase();
    if (RegExp(r'^(EAN|UPC)').hasMatch(format)) return QrContent(QrKind.product, text, title: text);
    if (lower.startsWith('wifi:')) {
      final f = _fields(text.substring(5));
      return QrContent(QrKind.wifi, raw, title: f['S'] ?? '', secret: (f['P'] ?? '').isEmpty ? null : f['P']);
    }
    if (text.startsWith('000201')) {
      final tags = _emv(text);
      if (tags['59'] != null) return QrContent(QrKind.qris, raw, title: tags['59'], detail: tags['60']);
    }
    if (lower.startsWith('begin:vcard') || lower.startsWith('mecard:')) {
      String? line(String key) =>
          RegExp('^$key[^:\\n]*:(.+)\$', multiLine: true, caseSensitive: false).firstMatch(text)?[1]?.trim();
      final me = lower.startsWith('mecard:') ? _fields(text.substring(7)) : const <String, String>{};
      final phone = me['TEL'] ?? line('TEL');
      return QrContent(
        QrKind.contact,
        raw,
        title: me['N'] ?? line('FN') ?? line('N'),
        detail: [?phone, ?(me['EMAIL'] ?? line('EMAIL'))].join('\n'),
        link: phone == null ? null : 'tel:${_digits(phone)}',
      );
    }
    if (lower.startsWith('tel:')) return QrContent(QrKind.phone, raw, title: text.substring(4), link: 'tel:${_digits(text)}');
    if (lower.startsWith('mailto:')) {
      return QrContent(QrKind.email, raw, title: text.substring(7).split('?').first, link: text);
    }
    final uri = Uri.tryParse(lower.startsWith('www.') ? 'https://$text' : text);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.contains('.')) {
      final chat = uri.host == 'wa.me' || uri.host == 'api.whatsapp.com';
      return QrContent(
        chat ? QrKind.whatsapp : QrKind.url,
        raw,
        title: chat ? '+${_digits(uri.host == 'wa.me' ? uri.path : uri.queryParameters['phone'] ?? '')}' : uri.host,
        detail: chat ? uri.queryParameters['text'] : '$uri',
        link: '$uri',
      );
    }
    return QrContent(QrKind.text, raw, title: text);
  }

  static String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  /// "K:value;K2:value2;;" where \; \: \, \\ stand for themselves.
  static Map<String, String> _fields(String s) {
    final out = <String, String>{};
    var key = '';
    final part = StringBuffer();
    var inKey = true;
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == r'\' && i + 1 < s.length) {
        part.write(s[++i]);
      } else if (c == ':' && inKey) {
        key = part.toString().toUpperCase();
        part.clear();
        inKey = false;
      } else if (c == ';') {
        if (!inKey) out[key] = part.toString();
        part.clear();
        inKey = true;
      } else {
        part.write(c);
      }
    }
    if (!inKey) out[key] = part.toString();
    return out;
  }

  /// QRIS follows EMVCo: two-digit tag, two-digit length, value.
  static Map<String, String> _emv(String s) {
    final out = <String, String>{};
    var i = 0;
    while (i + 4 <= s.length) {
      final n = int.tryParse(s.substring(i + 2, i + 4));
      if (n == null || i + 4 + n > s.length) break;
      out[s.substring(i, i + 2)] = s.substring(i + 4, i + 4 + n);
      i += 4 + n;
    }
    return out;
  }

  // Writing

  static String _escape(String s) => s.replaceAllMapped(RegExp(r'[\\;,:"]'), (m) => '\\${m[0]}');

  static String? makeLink(String v) {
    final t = v.trim();
    if (t.isEmpty || t.contains(RegExp(r'\s')) || !t.contains('.')) return null;
    return RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(t) ? t : 'https://$t';
  }

  /// 0812... becomes 62812..., which is the only form wa.me accepts.
  static String? makeWhatsapp(String number, String message) {
    var d = _digits(number);
    if (d.startsWith('0')) d = '62${d.substring(1)}';
    if (d.length < 9) return null;
    final text = message.trim();
    return 'https://wa.me/$d${text.isEmpty ? '' : '?text=${Uri.encodeComponent(text)}'}';
  }

  static String? makeWifi(String name, String password) {
    if (name.trim().isEmpty) return null;
    return password.isEmpty ? 'WIFI:T:nopass;S:${_escape(name)};;' : 'WIFI:T:WPA;S:${_escape(name)};P:${_escape(password)};;';
  }

  static String? makeContact(String name, String phone, String email) {
    if (name.trim().isEmpty || _digits(phone).length < 5) return null;
    String v(String s) => s.trim().replaceAllMapped(RegExp(r'[\\;,]'), (m) => '\\${m[0]}');
    return [
      'BEGIN:VCARD',
      'VERSION:3.0',
      'N:;${v(name)};;;',
      'FN:${v(name)}',
      'TEL;TYPE=CELL:${phone.trim()}',
      if (email.trim().isNotEmpty) 'EMAIL:${v(email)}',
      'END:VCARD',
    ].join('\n');
  }
}
