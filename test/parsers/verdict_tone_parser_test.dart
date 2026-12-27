import 'dart:convert';
import 'dart:io';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:dorar_hadith/src/parsers/hadith_parser.dart';
import 'package:dorar_hadith/src/parsers/record_parser.dart';
import 'package:dorar_hadith/src/parsers/sharh_parser.dart';
import 'package:html/parser.dart' as html;
import 'package:test/test.dart';

const _metadata = '''
<strong>الراوي: <span>راو</span></strong>
<strong>المحدث: <span>محدث</span></strong>
<strong>المصدر: <span>مصدر</span></strong>
<strong>الصفحة أو الرقم: <span>1</span></strong>
''';

DetailedHadith _record(String fields, {bool removeHtml = true}) =>
    RecordParser.parse(
      html
          .parse('''
        <div class="border-bottom" style="background-color:#FFB6C1">
          <article><h5>متن <em>محفوظ</em></h5></article>
          <div class="d-block">$_metadata$fields</div>
        </div>
      ''')
          .querySelector('.border-bottom')!,
      sourceUri: Uri.parse('https://dorar.net/h/test'),
      removeHtml: removeHtml,
    );

String _label(String style, {String raw = 'حسن'}) =>
    '<strong style="$style">خلاصة حكم المحدث: <span>$raw</span></strong>';

void main() {
  group('reviewed source fragments', () {
    final fixture = jsonDecode(
      File('test/fixtures/verdict_tones.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final row in fixture['cases'] as List<dynamic>) {
      final source = row as Map<String, dynamic>;
      test('${source['recordId']}: ${source['raw']}', () {
        final fields = source['labelHtml'] as String;
        final expected = VerdictTone.values.byName(
          source['expectedTone'] as String,
        );
        for (final removeHtml in [true, false]) {
          final record = _record(fields, removeHtml: removeHtml);
          expect(record.verdictTone, expected, reason: source['url'] as String);
          expect(record.hukm, source['raw']);
          expect(RecordParser.citation(record).verdictTone, expected);
          expect(record.rawMetadata.last.sourceHtml, contains(source['raw']));
        }
      });
    }
  });

  group('style decoding', () {
    final positive = [
      'background-color: #e8f5e9;',
      'BACKGROUND-COLOR: #E8F5E9 !IMPORTANT;',
      'background: rgb(232, 245, 233)',
      'background-color: rgba(232,245,233,1.0)',
      'background-color: #e8f5e9ff',
      'background-color: var( --dropdown_hover )',
    ];
    final negative = [
      'background-color: #FFB6C1;',
      'background: rgb(255, 182, 193)',
      'background-color: rgba(255,182,193,100%)',
    ];
    final unmarked = [
      '',
      'color: #e8f5e9',
      'background-color: red',
      'background-color: var(--future)',
      'background-color: var(--DROPDOWN_HOVER)',
      'background-color: rgba(232,245,233,0.3)',
      'background: linear-gradient(#e8f5e9,#FFB6C1)',
      'background-color: #e8f5e9; background-image: linear-gradient(red,blue)',
      'background-color: #e8f5e9; background-color: #FFB6C1',
      'background-color #e8f5e9',
    ];
    for (final (styles, expected) in [
      (positive, VerdictTone.positive),
      (negative, VerdictTone.negative),
      (unmarked, VerdictTone.unmarked),
    ]) {
      for (final style in styles) {
        test('$expected: $style', () {
          expect(_record(_label(style)).verdictTone, expected);
        });
      }
    }

    test('value-container style is read; conflicting parent is unmarked', () {
      const value = '<span style="background-color:#e8f5e9">حسن</span>';
      expect(
        _record('<strong>خلاصة حكم المحدث: $value</strong>').verdictTone,
        VerdictTone.positive,
      );
      expect(
        _record(
          '<strong style="background-color:#FFB6C1">'
          'خلاصة حكم المحدث: $value</strong>',
        ).verdictTone,
        VerdictTone.unmarked,
      );
    });

    test('unstyled wording, other fields and card colors supply no tone', () {
      for (final raw in ['صحيح', 'حسن', 'ضعيف', 'موضوع', 'كذاب']) {
        expect(_record(_label('', raw: raw)).verdictTone, VerdictTone.unmarked);
      }
      expect(
        _record(
          '<strong style="background-color:#e8f5e9">'
          'المصدر: <span>صحيح البخاري</span></strong>',
        ).verdictTone,
        VerdictTone.unmarked,
      );
    });
  });

  group('judgment selection', () {
    const grade =
        '<strong style="background-color:#FFB6C1">'
        'درجة الحديث: <span>ضعيف</span></strong>';
    const summary =
        '<strong style="background-color:#e8f5e9">'
        'خلاصة حكم المحدث: <span>صحيح</span></strong>';

    test('summary wins regardless of order; citation keeps grade tone', () {
      for (final fields in ['$grade$summary', '$summary$grade']) {
        final record = _record(fields);
        expect(record.grade, 'ضعيف');
        expect(record.hukm, 'صحيح');
        expect(record.verdictTone, VerdictTone.positive);
        final citation = RecordParser.citation(record);
        expect(citation.rawVerdict, 'ضعيف');
        expect(citation.verdictTone, VerdictTone.negative);
      }
    });

    test(
      'equal wording in two source fields does not borrow summary color',
      () {
        final record = _record('${grade.replaceFirst('ضعيف', 'صحيح')}$summary');
        expect(record.verdictTone, VerdictTone.positive);
        expect(RecordParser.citation(record).verdictTone, VerdictTone.negative);
      },
    );

    test('unstyled summary and placeholders keep current hukm precedence', () {
      for (final raw in ['حسن', '-']) {
        final record = _record('$grade${_label('', raw: raw)}');
        expect(record.hukm, raw);
        expect(record.verdictTone, VerdictTone.unmarked);
        expect(RecordParser.citation(record).verdictTone, VerdictTone.negative);
      }
    });

    test('empty summary uses grade; ambiguous label selection is unmarked', () {
      expect(
        _record('$grade${_label('', raw: '')}').verdictTone,
        VerdictTone.negative,
      );
      expect(_record('$summary$summary').verdictTone, VerdictTone.unmarked);
    });

    test('tone does not change source documents or raw metadata', () {
      final marked = _record(summary);
      final unmarked = _record(_label('', raw: 'صحيح'));
      expect(marked.content, unmarked.content);
      expect(marked.rawMetadata.last.sourceHtml, contains('#e8f5e9'));
      expect(marked.explainGrade, unmarked.explainGrade);
    });
  });

  test('Sharh header and embedded source judgments are independent', () {
    final headerLabel = _label('background-color:#e8f5e9');
    final embeddedLabel = _label('background-color:#FFB6C1', raw: 'ضعيف');
    final page =
        '''
      <div class="border-bottom"><article><h5>متن الرأس</h5></article>
        <div class="d-block">$_metadata
        $headerLabel
        </div>
      </div>
      <div id="sharh-text-content">
        <div><p>متن آخر</p>
          <div class="app-hadith-info">$_metadata
            $embeddedLabel
          </div>
        </div><hr><p>نص الشرح</p>
      </div>
    ''';
    final parsed = SharhParser.parseSharhPage(page, 'test');
    expect(parsed.record.verdictTone, VerdictTone.positive);
    expect(parsed.embeddedHadith!.verdictTone, VerdictTone.negative);
    final citation = parsed.document.blocks
        .map((b) => b.citation)
        .nonNulls
        .first;
    expect(citation.verdictTone, VerdictTone.negative);
    final unstyled = SharhParser.parseSharhPage(
      page.replaceAll('background-color:#FFB6C1', ''),
      'test',
    );
    expect(unstyled.embeddedHadith!.verdictTone, VerdictTone.unmarked);
  });

  test('quick label-plus-sibling layout remains unmarked', () {
    final metadata = HadithParser.parseHadithInfo(
      html
          .parse(
            '<div><span class="info-subtitle">درجة الحديث:</span>'
            '<span>صحيح</span></div>',
          )
          .querySelector('div')!,
    );
    expect(metadata.grade, 'صحيح');
    expect(metadata.gradeTone, VerdictTone.unmarked);
  });
}
