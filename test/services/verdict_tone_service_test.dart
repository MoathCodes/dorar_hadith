import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:dorar_hadith/src/services/cache_service.dart';
import 'package:drift/native.dart';
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../fixtures/mock_responses.dart';
import '../helpers/test_helpers.dart';

String _markFirst(String body) => body.replaceFirst(
  '<strong>خلاصة حكم المحدث:',
  '<strong style="background-color:#e8f5e9">خلاصة حكم المحدث:',
);

void main() {
  late CacheService cache;
  late DorarHttpClient http;
  late HadithService service;
  late String body;
  late int requests;
  setUp(() {
    requests = 0;
    cache = CacheService(database: CacheDatabase(NativeDatabase.memory()));
    http = DorarHttpClient(
      client: MockClient((request) async {
        requests++;
        return createUtf8Response(body, 200);
      }),
    );
    service = HadithService(client: http, cache: cache);
  });
  tearDown(() async {
    http.dispose();
    await cache.dispose();
  });

  test(
    'detail reuses cached raw source and keeps tone in both HTML modes',
    () async {
      body = _markFirst(mockHadithByIdResponse);
      final plain = await service.getById('123');
      final raw = await service.getById('123', removeHtml: false);
      expect(plain.verdictTone, VerdictTone.positive);
      expect(raw.verdictTone, VerdictTone.positive);
      expect(raw.provenance!.isCached, isTrue);
      expect(requests, 1);
    },
  );

  test(
    'site, specialist and category results retain their own highlights',
    () async {
      body = _markFirst(mockHadithSearchSiteResponse);
      final results = await service.searchViaSite(
        HadithSearchParams(value: 'test'),
      );
      expect(results.data.map((r) => r.verdictTone), [
        VerdictTone.positive,
        VerdictTone.unmarked,
      ]);
      final specialist = await service.searchViaSite(
        HadithSearchParams(value: 'test', specialist: true),
      );
      expect(specialist.data.single.verdictTone, VerdictTone.unmarked);
      final categories = CategoryService(client: http, cache: cache);
      final category = await categories.browse(
        CategoryBrowseParams(
          categoryId: CategoryId('f274e082cc20c93e2d217355f9ee05d4'),
        ),
      );
      expect(category.data.map((r) => r.verdictTone), [
        VerdictTone.positive,
        VerdictTone.unmarked,
      ]);
      expect(requests, 3);
    },
  );

  test('quick API stays unmarked without fetching site pages', () async {
    body = mockHadithSearchApiResponse;
    final results = await service.searchViaApi(
      HadithSearchParams(value: 'test'),
    );
    expect(results.data, isNotEmpty);
    expect(
      results.data.every((r) => r.verdictTone == VerdictTone.unmarked),
      isTrue,
    );
    expect(requests, 1);
  });

  test(
    'similar, alternate and Asbab children do not inherit the seed tone',
    () async {
      body = _markFirst(mockSimilarHadithsResponse);
      final similar = await service.getSimilarResult('123');
      expect(similar.data.source!.verdictTone, VerdictTone.positive);
      expect(similar.data.related.single.verdictTone, VerdictTone.unmarked);

      body = _markFirst(mockAlternateHadithResponse);
      final alternate = await service.getAlternates('123');
      expect(alternate.data.source!.verdictTone, VerdictTone.unmarked);
      expect(alternate.data.related.single.verdictTone, VerdictTone.positive);

      body = _markFirst(mockSimilarHadithsResponse);
      final asbab = await service.getAsbab('123');
      expect(asbab.data.source.verdictTone, VerdictTone.positive);
      expect(
        asbab.data.narrations.single.hadith.verdictTone,
        VerdictTone.unmarked,
      );
      expect(requests, 3);
    },
  );

  test(
    'Usul sources use explicit local judgments, not the seed or chain colors',
    () async {
      body = _markFirst(mockUsulHadithResponse).replaceFirst(
        '</h5>\n  </article>\n  <article>\n    <h5>\n      <span style="color:maroon">المصدر الثاني',
        '</h5><div class="d-block">'
            '<strong style="background-color:#FFB6C1">'
            'خلاصة حكم المحدث: <span>ضعيف</span></strong></div>'
            '</article><article><h5>'
            '<span style="color:maroon">المصدر الثاني',
      );
      final result = await service.getUsul('123');
      expect(result.data.hadith.verdictTone, VerdictTone.positive);
      expect(result.data.sources, hasLength(2));
      expect(result.data.sources.first.citation!.rawVerdict, 'ضعيف');
      expect(
        result.data.sources.first.citation!.verdictTone,
        VerdictTone.negative,
      );
      expect(
        result.data.sources.last.citation!.verdictTone,
        VerdictTone.unmarked,
      );
      expect(requests, 1);
    },
  );
}
