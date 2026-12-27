import 'dart:convert';
import 'dart:io';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:dorar_hadith/src/http/cached_transport.dart';
import 'package:dorar_hadith/src/services/cache_service.dart';
import 'package:drift/native.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// Pages opened on dorar.net on 2026-12-27, cut down to a few whole records.
Map<String, dynamic> sample(String name) => jsonDecode(
  File('test/fixtures/site_2026_12_27/$name.json').readAsStringSync(),
) as Map<String, dynamic>;

/// The address the page was opened at. The package asks `www` and sends page 1.
Matcher asksFor(String name) => predicate<Uri>((sent) {
  final page = Uri.parse(sample(name)['url'] as String);
  final query = Map.of(sent.queryParametersAll);
  if (sent.queryParameters['page'] == '1') query.remove('page');
  return sent.host.endsWith('dorar.net') &&
      sent.path == page.path &&
      jsonEncode(query) == jsonEncode(page.queryParametersAll);
}, 'the address of $name');

void main() {
  late String body;
  late List<Uri> requested;
  late DorarHttpClient client;
  late CacheService cache;
  late CachedDorarTransport transport;
  setUp(() {
    requested = [];
    client = DorarHttpClient(
      maxRetries: 1,
      client: MockClient((request) async {
        requested.add(request.url);
        return http.Response.bytes(utf8.encode(body), 200);
      }),
    );
    cache = CacheService(database: CacheDatabase(NativeDatabase.memory()));
    transport = CachedDorarTransport(client: client, cache: cache);
  });
  tearDown(() async {
    client.dispose();
    await cache.dispose();
  });
  void serve(String name) => body = sample(name)['body'] as String;

  group('widespread sayings that are not authentic', () {
    late InauthenticNarrationService service;
    setUp(() => service = InauthenticNarrationService(transport: transport));

    test('lists entries with their rulings and the last page', () async {
      serve('inauthentic_list');
      final page = await service.browse();
      expect(requested.single, asksFor('inauthentic_list'));
      expect(page.data.map((entry) => entry.id), ['2', '3', '4']);
      expect(page.data.first.ruling, 'باطل، وموضوع، وهو من أكاذيب الشيعة');
      expect(page.data.first.text, startsWith('((ورد عن أمير المؤمنين قال:'));
      expect(page.data.first.uri.path, '/fake-hadith/2');
      expect(page.data.map((entry) => entry.hasAuthenticAlternative), [
        false,
        false,
        true,
      ]);
      expect(page.metadata.totalPages, 94);
      expect(page.metadata.hasNextPage, isTrue);
      final entry = page.data.first;
      expect(
        InauthenticNarration.fromJson(
          jsonDecode(jsonEncode(entry.toJson())) as Map<String, dynamic>,
        ),
        entry,
      );
    });

    test('opens one entry and refuses a page about another', () async {
      serve('inauthentic_entry');
      expect((await service.getById('1')).text, startsWith('((عندما ذهب '));
      await expectLater(
        service.getById('5'),
        throwsA(isA<DorarParseException>()),
      );
      await expectLater(
        service.getById('../h/1'),
        throwsA(isA<DorarValidationException>()),
      );
    });

    test('gives the authentic hadith offered in its place', () async {
      serve('inauthentic_alternatives');
      final result = await service.getAlternatives('4');
      expect(requested.single.query, 'alts=1');
      expect(
        result.data.source.ruling,
        'كلها لا تصح، وهي ما بين باطل، وموضوع، وضعيف',
      );
      final hadith = result.data.hadiths.single;
      expect(hadith.recordId, HadithRecordId('fscvFaVk'));
      expect(body, contains('- ${hadith.hadith}</h5>'));
      expect(hadith.grade, 'حسن');
      expect(hadith.offersUsul, isTrue, reason: 'The link is /h/{id}/osoul');
      expect(hadith.explanationId, SharhId('78473'));
      expect(hadith.explanationReference!.rawLabel, startsWith('|'));
      expect(hadith.explanationReference!.label, 'شرح حديث مشابه');
    });

    test('an entry without its ruling is an error, not a hadith', () async {
      serve('inauthentic_entry');
      body = body.replaceAll('data-name="degree"', '');
      await expectLater(
        service.getById('1'),
        throwsA(isA<DorarParseException>()),
      );
    });
  });

  group('the sources Dorar relies on', () {
    late SourceCatalogueService service;
    setUp(() => service = SourceCatalogueService(transport: transport));

    test('editions keep their own words', () async {
      serve('hadith_editions');
      final editions = await service.getHadithEditions();
      expect(requested.single, asksFor('hadith_editions'));
      expect(editions.data, hasLength(3));
      final first = editions.data.first;
      expect(first.title, 'آداب البحث والمناظرة');
      expect(first.author, 'محمد الأمين الشنقيطي');
      expect(first.editor, 'سعود بن عبدالعزيز العريفي');
      expect(first.publisher, 'دار عالم الفوائد - مكة المكرمة');
      expect(first.edition, 'الأولى');
      expect(first.year.raw, '1426هـ');
      expect(editions.data[1].editor, 'بدون');
      expect(SourceEdition.fromJson(first.toJson()), first);
    });

    test('explanation sources and scholars', () async {
      serve('explanation_sources');
      final sources = await service.getExplanationSources();
      expect(sources.data[1].title, 'أحكام أهل الذمة');
      serve('scholar_biographies');
      final scholars = await service.getScholarBiographies();
      expect(scholars.data.first.name, 'سعيد بن المسيب');
      expect(
        scholars.data.first.biography,
        startsWith('هو سعيد بن المسيب بن حزن'),
      );
      expect(requested.last, asksFor('scholar_biographies'));
    });

    test('a changed page is an error, not an empty list', () async {
      body = '<html><body>صيانة</body></html>';
      await expectLater(
        service.getHadithEditions(),
        throwsA(isA<DorarParseException>()),
      );
    });
  });

  group('topic filters', () {
    late CategoryService service;
    final id = CategoryId('501a2ed19fdb5c247307c56d389cc8b7');
    setUp(() => service = CategoryService(client: client, cache: cache));

    for (final (name, params, filter, totals) in [
      ('topic', CategoryBrowseParams(categoryId: id), null, (604, 1638)),
      (
        'topic_qudsi',
        CategoryBrowseParams(categoryId: id, types: {HadithTypeFilter.qudsi}),
        ('tt[]', '1'),
        (16, 40),
      ),
      (
        'topic_weak',
        CategoryBrowseParams(
          categoryId: id,
          degrees: [HadithDegree.weakHadith],
        ),
        ('dd[]', '3'),
        (244, 338),
      ),
      (
        'topic_by_ruling',
        CategoryBrowseParams(categoryId: id, sort: HadithSort.degree),
        ('sort', 'degree'),
        (604, 1638),
      ),
    ]) {
      test('$name sends what the page sends', () async {
        serve(name);
        final page = await service.browse(params);
        expect(requested.single, asksFor(name));
        if (filter != null) {
          expect(requested.single.queryParameters[filter.$1], filter.$2);
        }
        expect(page.metadata.numberOfNonSpecialist, totals.$1);
        expect(page.metadata.numberOfSpecialist, totals.$2);
        expect(page.data, hasLength(2));
        for (final hadith in page.data) {
          expect(
            body,
            contains(RegExp('-\\s+${RegExp.escape(hadith.hadith)}')),
          );
          expect(hadith.recordId, isNotNull);
        }
      });
    }

    test('a topic saved by 0.7.0 loses only the dash of the list', () async {
      serve('topic');
      final fresh = (await service.browse(CategoryBrowseParams(categoryId: id)))
          .data
          .first;
      final saved = fresh.copyWith(hadith: '- ${fresh.hadith}').toJson();
      expect(
        DetailedHadith.fromJson(
          jsonDecode(jsonEncode(saved)) as Map<String, dynamic>,
        ),
        fresh,
      );
    });

    test('a topic saved as source HTML stays as it was', () async {
      serve('topic');
      final page = await service.browse(
        CategoryBrowseParams(categoryId: id, removeHtml: false),
      );
      for (final raw in page.data) {
        expect(raw.hadith, matches(RegExp(r'^\s*-')));
        expect(DetailedHadith.fromJson(raw.toJson()).hadith, raw.hadith);
      }
    });
  });

  test('copy text is what the copy button gives', () async {
    serve('copy');
    final service = HadithService(client: client, cache: cache);
    final text = await service.getCopyText('j0j8uiR3');
    expect(requested.single, asksFor('copy'));
    expect(normalizeArabicSearch(text), startsWith('صلاه الرجل في بيته'));
    expect(text, contains('خلاصة حكم المحدث: ضعيف'));
    expect(text, endsWith('https://dorar.net/h/j0j8uiR3'));
  });

  for (final status in [401, 403]) {
    test('$status says that Dorar refused, and is not retried', () async {
      var requests = 0;
      final refused = DorarHttpClient(
        client: MockClient((_) async {
          requests++;
          return http.Response('blocked', status);
        }),
      );
      await expectLater(
        refused.get('https://dorar.net/h/a'),
        throwsA(
          isA<DorarAccessDeniedException>().having(
            (error) => error.statusCode,
            'statusCode',
            status,
          ),
        ),
      );
      expect(requests, 1);
      refused.dispose();
    });
  }
}
