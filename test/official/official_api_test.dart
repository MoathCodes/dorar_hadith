import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

// The shapes and ids come from the examples in Dorar's documentation:
// https://dorar.net/api-services/hadith, read on 2026-12-27.
Map<String, dynamic> card(String id, {String text = 'إنما الأعمال بالنيات'}) =>
    {
      'id': id,
      'text': text,
      'narrator': 'عمر بن الخطاب',
      'muhaddith': 'البخاري',
      'source': 'صحيح البخاري',
      'page_or_number': '1',
      'grade': '[صحيح]',
      'degree': 1,
      'url': 'https://dorar.net/h/$id',
    };

void main() {
  late http.Request sent;
  late http.Response answer;
  late DorarOfficialApi api;
  void answers(Object json, [int status = 200]) =>
      answer = http.Response.bytes(utf8.encode(jsonEncode(json)), status);
  setUp(() {
    api = DorarOfficialApi(
      token: 'secret',
      client: MockClient((request) async {
        sent = request;
        return answer;
      }),
    );
  });

  test('search sends the documented names and reads the example', () async {
    answers({
      'meta': {'query': 'x', 'in': 'hadith', 'limit': 5, 'returned': 1},
      'data': [
        {
          ...card('45wXAdej', text: 'إنما <em>الأعمال</em> بالنيات'),
          'takhrij': 'أخرجه مسلم (1907)',
          'services': {
            'sharh': 'https://dorar.net/hadith/sharh/3429',
            'similar': 'https://dorar.net/h/45wXAdej?sims=1',
            'osoul': 'https://dorar.net/h/45wXAdej/osoul',
          },
          'includes': ['osoul', 'similar', 'something_new'],
        },
      ],
    });
    final results = await api.search(
      OfficialSearchParams(
        query: ' الأعمال بالنيات ',
        limit: 10,
        method: SearchMethod.exactMatch,
        degrees: const [HadithDegree.weakHadith, HadithDegree.authenticHadith],
        sources: [BookId('6216'), BookId('3088'), BookId('3088')],
        scholars: [ScholarId('256')],
        highlight: true,
        distinct: true,
      ),
    );
    expect(sent.method, 'GET');
    expect(sent.url.origin, 'https://dorar.net');
    expect(sent.url.path, '/api/v1/hadith/search');
    expect(sent.url.queryParameters, {
      'q': 'الأعمال بالنيات',
      'limit': '10',
      'degree': '1,3',
      'match': 'phrase',
      'highlight': '1',
      'source': '3088,6216',
      'muhaddith': '256',
      'distinct': '1',
    });
    expect(sent.headers['authorization'], 'Bearer secret');
    expect(
      sent.headers.keys.map((name) => name.toLowerCase()),
      isNot(contains('user-agent')),
      reason: 'This client does not pretend to be a browser',
    );

    final hadith = results.single;
    expect(hadith.plainText, 'إنما الأعمال بالنيات');
    expect(hadith.degree, HadithDegree.authenticHadith);
    expect(hadith.includes, {OfficialInclude.osoul, OfficialInclude.similar});
    expect(
      OfficialHadith.fromJson(
        jsonDecode(jsonEncode(hadith.toJson())) as Map<String, dynamic>,
      ),
      hadith,
    );

    final record = hadith.toDetailedHadith();
    expect(record.hadith, 'إنما الأعمال بالنيات');
    expect(record.grade, '[صحيح]');
    expect(record.webUri, hadith.url);
    expect(record.explanationId, SharhId('3429'));
    expect(record.offersUsul, isTrue);
    expect(record.verdictTone, VerdictTone.unmarked, reason: 'Never inferred');
  });

  test('explanation search', () async {
    answers({
      'data': [
        {...card('a'), 'sharh_id': 3429, 'sharh_excerpt': '… النية …'},
      ],
    });
    final results = await api.search(
      const OfficialSearchParams(
        query: 'النية',
        searchIn: OfficialSearchIn.sharh,
        sharhText: OfficialSharhText.excerpt,
      ),
    );
    expect(sent.url.queryParameters, {
      'q': 'النية',
      'in': 'sharh',
      'sharh_text': 'excerpt',
    });
    expect(results.single.sharhId, '3429');
    expect(results.single.sharhExcerpt, '… النية …');
  });

  test('one hadith with its additions', () async {
    answers({
      'meta': <String, Object>{},
      'data': {
        ...card('zSMCONRI'),
        'osoul': ['المصدر\nالإسناد', 'مصدر آخر'],
        'similar': [card('oQNEolf5')],
        'alt': [card('KfeeOSRU')],
        'linked_sharh': {
          ...card('E8zIKc0D'),
          'sharh': 'شرح الحديث',
          'relation': 'linked',
        },
      },
    });
    final hadith = await api.getById(
      'zSMCONRI',
      include: OfficialInclude.values.toSet(),
    );
    expect(sent.url.path, '/api/v1/hadith/zSMCONRI');
    expect(sent.url.queryParameters, {
      'include': 'sharh,osoul,similar,alt,linked_sharh',
    });
    expect(hadith.osoul, hasLength(2));
    expect(hadith.similar.single.id, 'oQNEolf5');
    expect(hadith.alternatives.single.id, 'KfeeOSRU');
    expect(hadith.sharh, isNull);
    expect(hadith.linkedSharh!.sharh, 'شرح الحديث');
    final record = hadith.toDetailedHadith();
    expect(record.offersUsul, isTrue);
    expect(record.hasSimilarHadith, isTrue);
    expect(record.hasAlternateHadithSahih, isTrue);

    await api.getById('zSMCONRI');
    expect(sent.url.hasQuery, isFalse);
  });

  test('filters give choices that other searches accept', () async {
    answers({
      'data': [
        {'id': 3088, 'name': 'صحيح مسلم'},
      ],
    });
    final books = await api.searchSources('صحيح', limit: 3);
    expect(sent.url.path, '/api/v1/hadith/filters/source');
    expect(books, [const ReferenceChoice(id: '3088', name: 'صحيح مسلم')]);
    await api.searchScholars('مسلم');
    expect(sent.url.path, '/api/v1/hadith/filters/muhaddith');
  });

  test('limits are checked before a request is spent', () async {
    final refused = throwsA(isA<DorarValidationException>());
    for (final params in [
      const OfficialSearchParams(query: 'ا'),
      OfficialSearchParams(query: 'ا' * 201),
      const OfficialSearchParams(query: 'نية', limit: 11),
      OfficialSearchParams(
        query: 'نية',
        sources: List.generate(11, (i) => BookId('${i + 1}')),
      ),
      const OfficialSearchParams(
        query: 'نية',
        distinct: true,
        searchIn: OfficialSearchIn.sharh,
      ),
    ]) {
      await expectLater(api.search(params), refused);
    }
    await expectLater(api.searchSources('ص'), refused);
    await expectLater(api.searchSources('صحيح', limit: 4), refused);
    await expectLater(api.getById('../search'), refused);
  });

  for (final (status, code, matcher) in [
    (401, 'token_invalid', isA<DorarAccessDeniedException>()),
    (403, 'include_not_allowed', isA<DorarAccessDeniedException>()),
    (404, 'not_found', isA<DorarNotFoundException>()),
    (422, 'invalid_request', isA<DorarValidationException>()),
    (429, 'rate_limit_exceeded', isA<DorarRateLimitException>()),
    (503, 'search_unavailable', isA<DorarServerException>()),
    (302, 'moved', isA<DorarServerException>()),
  ]) {
    test('$status becomes a typed error that names the code', () async {
      answers({
        'error': {'code': code},
      }, status);
      await expectLater(
        api.getById('a'),
        throwsA(
          matcher.having(
            (error) => error.details?['code'],
            'code',
            status == 302 ? isNull : code,
          ),
        ),
      );
      expect(sent.followRedirects, isFalse);
    });
  }

  test('a card without its ruling is an error', () async {
    answers({'data': card('a')..remove('grade')});
    await expectLater(api.getById('a'), throwsA(isA<DorarParseException>()));
  });

  test('damaged text is an error, not a hadith', () async {
    answer = http.Response.bytes([
      ...utf8.encode('{"data":{"id":"a","text":"'),
      0xd8,
      ...utf8.encode('","grade":"[صحيح]","url":"https://dorar.net/h/a"}}'),
    ], 200);
    await expectLater(api.getById('a'), throwsA(isA<DorarParseException>()));
  });

  test('a failed secure connection is a network error', () async {
    final blocked = DorarOfficialApi(
      token: 'secret',
      client: MockClient((_) => throw const HandshakeException('refused')),
    );
    await expectLater(
      blocked.getById('a'),
      throwsA(isA<DorarNetworkException>()),
    );
  });

  test('a slow answer times out', () async {
    final slow = DorarOfficialApi(
      token: 'secret',
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) => Completer<http.Response>().future),
    );
    await expectLater(slow.getById('a'), throwsA(isA<DorarTimeoutException>()));
  });

  test('an app goes through its own server, without the token', () async {
    final app = DorarOfficialApi.throughServer(
      Uri.parse('https://example.com/dorar/'),
      headers: const {'X-App': '1'},
      client: MockClient((request) async {
        sent = request;
        return answer;
      }),
    );
    answers({'data': card('a')});
    await app.getById('a');
    expect(sent.url, Uri.parse('https://example.com/dorar/a'));
    expect(sent.headers['x-app'], '1');
    expect(
      sent.headers.keys.map((name) => name.toLowerCase()),
      isNot(contains('authorization')),
    );
    expect(
      () => DorarOfficialApi.throughServer(Uri.parse('http://example.com')),
      throwsArgumentError,
    );
  });
}
