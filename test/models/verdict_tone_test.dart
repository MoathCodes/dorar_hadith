import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:test/test.dart';

const _historical = {
  'hadith': 'متن محفوظ',
  'rawi': 'راو',
  'mohdith': 'محدث',
  'book': 'مصدر',
  'numberOrPage': '1',
  'grade': 'صحيح',
};

Map<String, dynamic> _toJson(HadithBase record) => switch (record) {
  DetailedHadith() => record.toJson(),
  Hadith() => record.toJson(),
  ExplainedHadith() => record.toJson(),
  _ => throw StateError('Unexpected model'),
};

void main() {
  final models = <String, HadithBase Function(Map<String, dynamic>)>{
    'Hadith': Hadith.fromJson,
    'DetailedHadith': DetailedHadith.fromJson,
    'ExplainedHadith': ExplainedHadith.fromJson,
  };
  for (final model in models.entries) {
    group(model.key, () {
      test('historical, null and future values become unmarked', () {
        for (final json in [
          _historical,
          {..._historical, 'verdictTone': null},
          {..._historical, 'verdictTone': 'future'},
        ]) {
          final record = model.value(json);
          expect(record.verdictTone, VerdictTone.unmarked);
          expect(record.grade, 'صحيح');
          expect(record.hadith, 'متن محفوظ');
        }
      });

      test('all tones round-trip through JSON', () {
        for (final tone in VerdictTone.values) {
          final record = model.value({
            ..._historical,
            'verdictTone': tone.name,
          });
          final encoded = _toJson(record);
          expect(record.verdictTone, tone);
          expect(encoded['verdictTone'], tone.name);
          expect(model.value(encoded).verdictTone, tone);
        }
      });
    });
  }

  test('historical conversion retains an observed tone', () {
    final original = ExplainedHadith.fromJson({
      ..._historical,
      'verdictTone': 'negative',
    });
    expect(original.toDetailedHadith().verdictTone, VerdictTone.negative);
  });

  test('Verdict keeps opaque enrichment and uses safe tone defaults', () {
    for (final extra in [
      <String, dynamic>{},
      {'tone': null},
      {'tone': 'future'},
    ]) {
      final verdict = Verdict.fromJson({
        'raw': 'حكم المصدر',
        'classification': 'legacy classification',
        'scope': 'legacy scope',
        'evidence': 'legacy evidence',
        ...extra,
      });
      expect(verdict.tone, VerdictTone.unmarked);
      expect(verdict.toJson()['classification'], 'legacy classification');
      expect(verdict.toJson()['scope'], 'legacy scope');
      expect(verdict.toJson()['evidence'], 'legacy evidence');
    }
    for (final tone in VerdictTone.values) {
      final original = Verdict(raw: 'حكم المصدر', tone: tone);
      expect(Verdict.fromJson(original.toJson()), original);
      expect(original.toJson()['tone'], tone.name);
    }
    expect(
      const Verdict(raw: 'حكم', tone: VerdictTone.positive),
      isNot(const Verdict(raw: 'حكم', tone: VerdictTone.negative)),
    );
  });

  test('citation getter uses its own verdict and is not redundant JSON', () {
    const citation = Citation(
      source: 'مصدر',
      verdict: Verdict(raw: 'حكم', tone: VerdictTone.negative),
    );
    expect(citation.verdictTone, VerdictTone.negative);
    expect(
      Citation.fromJson(citation.toJson()).verdictTone,
      VerdictTone.negative,
    );
    expect(citation.toJson(), isNot(contains('verdictTone')));
    expect(const Citation(source: 'مصدر').verdictTone, VerdictTone.unmarked);
  });

  test('Sharh tone is the header tone without changing string accessors', () {
    final header = DetailedHadith.fromJson({
      ..._historical,
      'verdictTone': 'positive',
      'explainGrade': 'حكم آخر',
    });
    final embedded = header.copyWith(verdictTone: VerdictTone.negative);
    final sharh = Sharh(hadith: header, embeddedHadith: embedded);
    expect(sharh.verdictTone, VerdictTone.positive);
    expect(sharh.embeddedHadith!.verdictTone, VerdictTone.negative);
    expect(sharh.verdict, 'صحيح');
    expect(sharh.hadith.hukm, 'حكم آخر');
    expect(Sharh.fromJson(sharh.toJson()).verdictTone, VerdictTone.positive);
  });
}
