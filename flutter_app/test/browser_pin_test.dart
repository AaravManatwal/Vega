import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vega/core/browser_share_server.dart';

Future<(int, String)> _get(int port, String path) async {
  final c = HttpClient();
  try {
    final req = await c.getUrl(Uri.parse('http://127.0.0.1:$port$path'));
    final res = await req.close();
    final body = await res.transform(const SystemEncoding().decoder).join();
    return (res.statusCode, body);
  } finally {
    c.close(force: true);
  }
}

void main() {
  test('portal asks for a PIN, accepts the right one, locks after 5 wrong tries', () async {
    final server = BrowserShareServer();
    final port = await server.start(preferredPort: 0);
    addTearDown(server.stop);

    final pin = server.accessKey;
    expect(RegExp(r'^\d{6}$').hasMatch(pin), isTrue);

    final (s0, b0) = await _get(port, '/');
    expect(s0, 200);
    expect(b0.contains('PIN'), isTrue);

    final (s1, b1) = await _get(port, '/?k=$pin');
    expect(s1, 200);
    expect(b1.contains('Enter the 6-digit PIN'), isFalse);

    final (s2, _) = await _get(port, '/api/files');
    expect(s2, 401);

    final wrong = pin == '000000' ? '111111' : '000000';
    for (var i = 0; i < 5; i++) {
      await _get(port, '/?k=$wrong');
    }
    final (s3, _) = await _get(port, '/?k=$wrong');
    expect(s3, 429);
  });
}
