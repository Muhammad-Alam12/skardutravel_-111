import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/id.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/core/widgets/simple_markdown.dart';

void main() {
  group('Validators', () {
    test('required', () {
      expect(Validators.required(null, 'Name'), 'Name is required');
      expect(Validators.required('   '), isNotNull);
      expect(Validators.required('Ali'), isNull);
    });

    test('password needs 6 characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('numbers', () {
      expect(Validators.positiveNumber('0'), isNotNull);
      expect(Validators.positiveNumber('-3'), isNotNull);
      expect(Validators.positiveNumber('abc'), isNotNull);
      expect(Validators.positiveNumber('4500'), isNull);
      expect(Validators.number('35.3'), isNull);
      expect(Validators.number('x'), isNotNull);
    });
  });

  group('Formatters', () {
    test('pkr rounds and groups', () => expect(Fmt.pkr(12500.4), 'Rs 12,500'));
    test('apiDate', () => expect(Fmt.apiDate(DateTime(2026, 7, 4)), '2026-07-04'));
    test('duration', () {
      expect(Fmt.duration(45), '45 min');
      expect(Fmt.duration(135), '2 h 15 min');
    });
    test('km', () {
      expect(Fmt.km(3.25), '3.3 km');
      expect(Fmt.km(120), '120 km');
      expect(Fmt.km(null), '');
    });
  });

  group('json helpers', () {
    test('are tolerant', () {
      expect(asDouble('12.5'), 12.5);
      expect(asDouble(null, 1), 1);
      expect(asInt(3.9), 3);
      expect(asInt('7'), 7);
      expect(asBool('true'), isTrue);
      expect(asBool(1), isTrue);
      expect(asStringList(['a', null, 2]), ['a', '2']);
      expect(asMapList([{'a': 1}, 'x']).length, 2);
    });
  });

  test('client refs are unique uuid-v4 strings', () {
    final a = newClientRef();
    final b = newClientRef();
    expect(a, isNot(b));
    expect(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(a), isTrue);
  });

  test('SimpleMarkdown splits bold spans and cleans links', () {
    final spans = SimpleMarkdown.inline('Carry **cash** always');
    expect(spans.map((s) => s.text).toList(), ['Carry ', 'cash', ' always']);
    expect(SimpleMarkdown.clean('See [NDMA](https://ndma.gov.pk)'), 'See NDMA (https://ndma.gov.pk)');
  });
}
