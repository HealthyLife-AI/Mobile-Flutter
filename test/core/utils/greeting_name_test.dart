import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/utils/greeting_name.dart';

/// The name the home screen greets with. Arabic compound names keep their
/// prefix or suffix ("عبد الرحمن", not "عبد"); when the rule is unsure the
/// greeting has no name rather than a wrong one. Generic name patterns only.
void main() {
  group('single first name', () {
    test('takes the first word', () {
      expect(greetingName('سارة علي'), 'سارة');
      expect(greetingName('Sara Ali Hassan'), 'Sara');
    });
    test('a single joined word stays whole', () {
      expect(greetingName('عبدالله محمد'), 'عبدالله');
      expect(greetingName('Abdullah Omar'), 'Abdullah');
    });
    test('extra spaces do not matter', () {
      expect(greetingName('  سارة    علي  '), 'سارة');
    });
  });

  group('prefix + next word', () {
    test('عبد', () {
      expect(greetingName('عبد الرحمن خالد'), 'عبد الرحمن');
      expect(greetingName('عبد الله'), 'عبد الله');
    });
    test('أبو / ابو and أم / ام', () {
      expect(greetingName('أبو بكر سالم'), 'أبو بكر');
      expect(greetingName('ابو بكر سالم'), 'ابو بكر');
      expect(greetingName('أم كلثوم أحمد'), 'أم كلثوم');
      expect(greetingName('ام كلثوم أحمد'), 'ام كلثوم');
    });
    test('Latin spellings, any case', () {
      expect(greetingName('Abdul Rahman Khalid'), 'Abdul Rahman');
      expect(greetingName('abdel aziz omar'), 'abdel aziz');
      expect(greetingName('Abu Bakr Salem'), 'Abu Bakr');
      expect(greetingName('Umm Kulthum Ahmed'), 'Umm Kulthum');
    });
    test('a standalone article is carried with the next word', () {
      expect(greetingName('Abd al Rahman Khalid'), 'Abd al Rahman');
      expect(greetingName('عبد ال رحمن'), 'عبد ال رحمن');
    });
  });

  group('word + suffix', () {
    test('Arabic endings', () {
      expect(greetingName('نور الدين محمد'), 'نور الدين');
      expect(greetingName('جاد الله سالم'), 'جاد الله');
      expect(greetingName('سيف الإسلام علي'), 'سيف الإسلام');
    });
    test('Latin endings', () {
      expect(greetingName('Nour al-Din Ahmed'), 'Nour al-Din');
      expect(greetingName('Nour El Din Ahmed'), 'Nour El Din');
      expect(greetingName('Saif Ullah Khan'), 'Saif Ullah');
    });
  });

  group('unsure: no name', () {
    test('a prefix with nothing after it', () {
      expect(greetingName('عبد'), isNull);
      expect(greetingName('Abu'), isNull);
      expect(greetingName('عبد ال'), isNull);
    });
    test('empty, digits or an email', () {
      expect(greetingName(''), isNull);
      expect(greetingName('   '), isNull);
      expect(greetingName('user123'), isNull);
      expect(greetingName('someone@example.com'), isNull);
    });
    test('longer than fits the greeting', () {
      expect(greetingName('عبد الرحمنالرحمنالرحمنالرحمن علي'), isNull);
    });
  });
}
