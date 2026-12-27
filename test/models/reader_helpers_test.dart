import 'dart:convert';
import 'dart:io';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:dorar_hadith/src/parsers/sharh_parser.dart';
import 'package:dorar_hadith/src/services/cache_service.dart';
import 'package:drift/native.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

const quick = Hadith(
  hadith: 'إنما الأعمال بالنيات',
  rawi: 'عمر بن الخطاب',
  mohdith: 'البخاري',
  book: 'صحيح البخاري',
  numberOrPage: '1',
  grade: '[صحيح]',
);
const detailed = DetailedHadith(
  hadith: 'إنما الأعمال بالنيات',
  rawi: 'عمر بن الخطاب',
  mohdith: 'البخاري',
  book: 'صحيح البخاري',
  numberOrPage: '1',
  grade: '[صحيح]',
  hadithId: 'abc-D_1',
);

void main() {
  group('record key', () {
    test('is the id, or a fixed hash of the source fields', () {
      expect(detailed.recordKey, 'abc-D_1');
      // Written down so that a change here is noticed: apps have saved it.
      expect(
        quick.recordKey,
        'sha256:36f82362a681be76052cff8819f84870afb51ac4bc8a27e9e80dfc00448bc21b',
      );
      expect(detailed.copyWith(hadithId: '').recordKey, quick.recordKey);
      expect(
        quick.copyWith(book: 'a|b', numberOrPage: 'c').recordKey,
        isNot(quick.copyWith(book: 'a', numberOrPage: 'b|c').recordKey),
      );
    });

    test('two rulings on one narration in one book have two keys', () async {
      final page = jsonDecode(
        File('test/fixtures/api_snapshots/hadith_search_api.json')
            .readAsStringSync(),
      ) as Map;
      final cache = CacheService(
        database: CacheDatabase(NativeDatabase.memory()),
      );
      final client = DorarHttpClient(
        client: MockClient(
          (_) async =>
              http.Response.bytes(utf8.encode(page['body'] as String), 200),
        ),
      );
      final results = (await HadithService(
        client: client,
        cache: cache,
      ).searchViaApi(const HadithSearchParams(value: 'النية'))).data;
      await cache.dispose();
      final quoted = results.where((r) => r.numberOrPage == '6/382').toList();
      expect(quoted.map((r) => r.hadith).toSet(), hasLength(1));
      expect(quoted.map((r) => r.grade).toSet(), hasLength(2));
      expect(
        results.map((r) => r.recordKey).toSet(),
        hasLength(results.toSet().length),
      );
    });

    test('still finds a bookmark saved under the old key', () {
      final old = 'صحيح البخاري|1|عمر بن الخطاب|${quick.hadith.hashCode}';
      expect(quick.matchesRecordKey(old), isTrue);
      expect(quick.matchesRecordKey(quick.recordKey), isTrue);
      expect(detailed.matchesRecordKey('abc-D_1'), isTrue);
      expect(detailed.matchesRecordKey(old), isFalse);
      expect(quick.matchesRecordKey('other'), isFalse);
    });

    test('hasSameContentAs compares what the reader sees', () {
      expect(
        detailed.hasSameContentAs(detailed.copyWith(hadithId: null)),
        isTrue,
      );
      expect(
        detailed.hasSameContentAs(detailed.copyWith(grade: 'ضعيف')),
        isFalse,
      );
      final unlocated = detailed.copyWith(hadithId: null, numberOrPage: '-');
      expect(unlocated.hasSameContentAs(unlocated), isFalse);
    });
  });

  group('ids', () {
    test('old or damaged ids give null instead of an error', () {
      expect(detailed.recordId, HadithRecordId('abc-D_1'));
      expect(detailed.webUri, Uri.parse('https://dorar.net/h/abc-D_1'));
      final damaged = detailed.copyWith(hadithId: 'a/b', bookId: 'x');
      expect(damaged.recordId, isNull);
      expect(damaged.webUri, isNull);
      expect(damaged.sourceId, isNull);
      expect(SharhId.tryParse('0'), isNull);
      expect(SharhId.tryParse(null), isNull);
      expect(CategoryId.tryParse('a b'), isNull);
    });

    test('public pages use the addresses that work', () {
      // https://dorar.net/sharh/2981 answered 404 on 2026-12-27.
      expect(
        SharhId('2981').webUri,
        Uri.parse('https://dorar.net/hadith/sharh/2981'),
      );
      expect(
        ScholarId('256').webUri,
        Uri.parse('https://dorar.net/hadith/mhd/256'),
      );
      const badge = HadithCategory(id: 'f27', name: 'صلاة');
      expect(
        badge.toThematicCategory(),
        ThematicCategory(
          id: 'f27',
          name: 'صلاة',
          uri: Uri.parse('https://dorar.net/hadith-category/cat/f27'),
        ),
      );
    });

    test('explanation and sources are found in old and new fields', () {
      expect(detailed.explanationId, isNull);
      expect(detailed.offersUsul, isFalse);
      final old = detailed.copyWith(
        hasUsulHadith: true,
        sharhMetadata: const SharhMetadata(id: '7'),
      );
      expect(old.explanationId, SharhId('7'));
      expect(old.offersUsul, isTrue);
      final current = detailed.copyWith(
        usulAvailability: Availability.advertised,
        explanationReference: ExplanationReference(
          id: '9',
          uri: Uri.parse('https://dorar.net/hadith/sharh/9'),
        ),
        sharhMetadata: const SharhMetadata(id: '7'),
      );
      expect(current.explanationId, SharhId('9'));
      expect(current.offersUsul, isTrue);
    });
  });

  group('rulings', () {
    test('a dash is a missing value', () {
      for (final value in [null, '', ' ', '-', ' – ', '—', 'ـ']) {
        expect(hasSourceValue(value), isFalse, reason: '$value');
      }
      expect(hasSourceValue('- صحيح'), isTrue);
      expect(quick.copyWith(grade: '-').rulings, isEmpty);
    });

    test('equal grade and summary are shown once', () {
      final same = detailed.copyWith(
        explainGrade: '[صحيح]',
        verdictTone: VerdictTone.positive,
      );
      expect(same.rulings, [
        const SourceRuling(
          field: RulingField.grade,
          text: '[صحيح]',
          tone: VerdictTone.positive,
        ),
      ]);
    });

    test('two rulings never share a tone', () {
      final two = detailed.copyWith(
        grade: 'صحيح',
        explainGrade: 'إسناده ضعيف',
        verdictTone: VerdictTone.negative,
      );
      expect(two.rulings.map((r) => (r.field, r.text, r.tone)), [
        (RulingField.grade, 'صحيح', VerdictTone.unmarked),
        (RulingField.summary, 'إسناده ضعيف', VerdictTone.negative),
      ]);
    });
  });

  group('highlighting', () {
    test('covers the original letters with their diacritics', () {
      const text = 'إِنَّمَا الأعْمَالُ بالنِّيَّاتِ، والأعمال';
      final matches = findArabicMatches(text, ' الاعمال ');
      expect(matches.map((range) => range.extract(text)), [
        'الأعْمَالُ',
        'الأعمال',
      ]);
      expect(findArabicMatches(text, 'انما  الاعمال').single.start, 0);
      expect(
        findArabicMatches('في\n  الصلاةِ', 'في الصلاه').single,
        const TextRange(0, 12),
      );
    });

    test('an empty or absent query matches nothing', () {
      expect(findArabicMatches('نص', ''), isEmpty);
      expect(findArabicMatches('نص', ' ًٌ '), isEmpty);
      expect(findArabicMatches('نص', 'غيره'), isEmpty);
    });
  });

  test('paragraphs keep every word of all 24 saved explanations', () {
    final files = Directory('test/fixtures/upstream')
        .listSync()
        .whereType<File>()
        .where((f) => f.uri.pathSegments.last.startsWith('sharh_'));
    var links = 0;
    for (final file in files) {
      final page = jsonDecode(file.readAsStringSync()) as Map;
      final id = RegExp(r'\d+').firstMatch(file.uri.pathSegments.last)![0]!;
      final document = SharhParser.parseSharhPage(
        page['body'] as String,
        id,
      ).document;
      final paragraphs = documentParagraphs(document);
      String letters(String text) => text.replaceAll(RegExp(r'\s'), '');
      expect(
        letters(paragraphs.map((p) => p.text).join()),
        letters(documentRenderTokens(document).map((t) => t.text).join()),
        reason: id,
      );
      for (final paragraph in paragraphs) {
        expect(paragraph.text, paragraph.text.trim());
        expect(paragraph.text, isNotEmpty);
        expect(paragraph.range.extract(document.sourceText), paragraph.text);
        links += paragraph.tokens.where((t) => t.link != null).length;
      }
      expect(
        documentParagraphs(document, commentaryOnly: true).map((p) => p.kind),
        isNot(contains(BlockKind.narration)),
      );
    }
    expect(links, greaterThan(0));
  });

  test('a word that Dorar explains carries its explanation', () {
    final document = DocumentParser.parse(
      ' - الصيام <a class="hist-link" data-toggle="popover" '
      'data-content="الجنة: ما يتقى به الأذى">جنة</a>',
      defaultKind: BlockKind.narration,
    );
    final word = documentParagraphs(document).single.tokens.last;
    expect(word.text, 'جنة');
    expect(word.glossary!.definition, 'الجنة: ما يتقى به الأذى');
    expect(word.link, isNull);
  });

  test('a query is the text or any optional phrase', () {
    expect(const HadithSearchParams(value: ' ').hasQuery, isFalse);
    expect(const HadithSearchParams(value: 'نية').hasQuery, isTrue);
    expect(
      const HadithSearchParams(
        value: '',
        optionalPhrases: ['', 'نية'],
      ).hasQuery,
      isTrue,
    );
    expect(Validators.maxOptionalPhrases, 4);
  });

  test('a reference item becomes a filter choice', () {
    const item = BookItem(id: '3088', name: 'صحيح مسلم');
    expect(
      ReferenceChoice.fromItem(item),
      const ReferenceChoice(id: '3088', name: 'صحيح مسلم'),
    );
  });

  group('a saved record that no longer opens', () {
    test('keeps its plain fields', () {
      final json = {
        ...detailed.copyWith(verdictTone: VerdictTone.positive).toJson(),
        'content': {'schemaVersion': 1, 'sourceText': 'cut'},
      };
      expect(() => DetailedHadith.fromJson(json), throwsA(anything));
      expect(
        DetailedHadith.recoverFromJson(json),
        detailed.copyWith(verdictTone: VerdictTone.positive),
      );
    });

    test('is not made up when a required field is missing', () {
      final json = detailed.toJson()..remove('grade');
      expect(DetailedHadith.recoverFromJson(json), isNull);
    });
  });
}
