import 'package:flutter_test/flutter_test.dart';
import 'package:urclinic_clinic_app/core/network/media_url.dart';

void main() {
  const base = 'https://api.test/v1/clinic';

  test('a path from the server gets its host, not the API path', () {
    expect(
      mediaUrl('/storage/gallery/a.jpg', baseUrl: base),
      'https://api.test/storage/gallery/a.jpg',
    );
    expect(
      mediaUrl('/storage/a.jpg', baseUrl: 'http://10.0.2.2:8000/v1/clinic'),
      'http://10.0.2.2:8000/storage/a.jpg',
    );
  });

  test('a full address is kept, and no address is no picture', () {
    const full = 'https://cdn.test/a.png';
    expect(mediaUrl(full, baseUrl: base), full);
    expect(mediaUrl(null, baseUrl: base), isNull);
    expect(mediaUrl('', baseUrl: base), isNull);
  });
}
