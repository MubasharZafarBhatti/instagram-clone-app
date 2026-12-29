import 'package:flutter_test/flutter_test.dart';
import 'package:instagram_clone/services/api_service.dart';

void main() {
  test('media cannot point to unrelated or insecure servers', () {
    for (final url in ['http://res.cloudinary.com/demo', 'https://example.org/test', '//example.org/test', 'file:///private']) {
      expect(ApiService.fullMediaUrl(url), isEmpty);
    }
    const image = 'https://res.cloudinary.com/demo/image/upload/sample.jpg';
    expect(ApiService.fullMediaUrl(image), image);
  });
}
