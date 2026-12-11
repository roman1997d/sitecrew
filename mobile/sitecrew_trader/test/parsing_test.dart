import 'package:flutter_test/flutter_test.dart';
import 'package:sitecrew_trader/core/config.dart';
import 'package:sitecrew_trader/core/parsing.dart';

void main() {
  test('resolveMediaUrl joins relative upload paths', () {
    expect(resolveMediaUrl('/uploads/a.jpg'), '${AppConfig.origin}/uploads/a.jpg');
    expect(resolveMediaUrl('https://cdn.example/a.jpg'), 'https://cdn.example/a.jpg');
    expect(resolveMediaUrl(''), isNull);
    expect(resolveMediaUrl(null), isNull);
  });

  test('parsers tolerate API values', () {
    expect(asInt('12'), 12);
    expect(asInt(3.8), 3);
    expect(asStringList(['Carpenter', 1]), ['Carpenter', '1']);
    expect(asStringList(null), isEmpty);
    expect(asMapList([
      {'id': 1},
    ]).single['id'], 1);
  });
}
