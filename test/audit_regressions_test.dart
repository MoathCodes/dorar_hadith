import 'dart:io';
import 'dart:convert';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:dorar_hadith/src/services/cache_service.dart';
import 'package:dorar_hadith/src/models/cache_entry.dart';
import 'package:dorar_hadith/src/parsers/hadith_parser.dart';
import 'package:dorar_hadith/src/parsers/record_parser.dart';
import 'package:drift/native.dart';
import 'package:html/parser.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

class FailingMaintenanceDatabase extends CacheDatabase {
  FailingMaintenanceDatabase() : super(NativeDatabase.memory());
  int calls = 0;
  @override
  Future<void> clearExpiredCache([DateTime? now]) async {
    calls++;
    throw StateError('unavailable');
  }
}

class MutableLoader implements AssetLoader {
  String data = '[{"key":"1","value":"first"},{"key":"2"}]';
  int calls = 0;
  @override
  Future<String> loadString(String path) async {
    calls++;
    return data;
  }
}

class FailingWriteDatabase extends CacheDatabase {
  FailingWriteDatabase() : super(NativeDatabase.memory());
  @override
  Future<void> insertOrUpdateCacheEntry(CacheTableCompanion entry) async {
    throw StateError('write failed');
  }
}

CacheEntry entry(String key) {
  final now = DateTime.now();
  return CacheEntry(
    key: key,
    body: 'body',
    header: '',
    createdAt: now,
    expiresAt: now.add(const Duration(days: 7)),
  );
}

void main() {
  test(
    'failed persistent write does not create a memory-only cache hit',
    () async {
      final service = CacheService(database: FailingWriteDatabase());
      addTearDown(service.dispose);
      await expectLater(service.set(entry('failed')), throwsStateError);
      expect(await service.get('failed'), isNull);
    },
  );
  test('captured category records expose values rather than label spans', () {
    final capture = jsonDecode(
      File(
        'test/fixtures/upstream/category_501a2ed19fdb5c247307c56d389cc8b7_1.json',
      ).readAsStringSync(),
    ) as Map;
    final blocks = parse(capture['body'] as String)
        .querySelectorAll('#home .border-bottom');
    expect(blocks.length, greaterThan(1));
    for (final block in blocks) {
      final record = RecordParser.parse(
        block,
        sourceUri: Uri.parse(capture['url'] as String),
      );
      final judgment = record.rawMetadata.singleWhere(
        (field) => field.label == 'خلاصة حكم المحدث',
      );
      final source = parseFragment(judgment.sourceHtml)
          .querySelectorAll('span')
          .last
          .text
          .trim();
      expect(record.explainGrade, source);
      expect(judgment.value, source);
      expect(record.rawi, isNot('الراوي :'));
      expect(record.book, isNot('المصدر :'));
    }
  });
  test('cache construction does not launch unawaited maintenance', () async {
    final db = FailingMaintenanceDatabase();
    final service = CacheService(database: db);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(db.calls, 0);
    for (var i = 0; i < 49; i++) {
      await service.set(entry('$i'));
    }
    await expectLater(service.set(entry('49')), throwsStateError);
    expect(db.calls, 1);
    await service.dispose();
  });
  test('TTL overrides apply to direct, async and sync cache writes', () async {
    final cache = InMemoryCacheManager();
    cache.set(entry('direct'), ttl: Duration.zero);
    expect(cache.get('direct'), isNull);
    final asyncValue = await cache.getOrSet(
      'async',
      () async => entry('async'),
      ttl: Duration.zero,
    );
    expect(asyncValue.isExpired, isTrue);
    expect(cache.get('async'), isNull);
    final syncValue = cache.getOrSetSync(
      'sync',
      () => entry('sync'),
      ttl: Duration.zero,
    );
    expect(syncValue.isExpired, isTrue);
    expect(cache.get('sync'), isNull);
    final original = entry('original');
    cache.set(original);
    expect(cache.get('original')!.expiresAt, original.expiresAt);
    final short = await cache.getOrSet(
      'short',
      () async => entry('short'),
      ttl: const Duration(minutes: 1),
    );
    expect(
      short.expiresAt.difference(DateTime.now()).inSeconds,
      inInclusiveRange(58, 60),
    );
  });
  for (final kind in ['book', 'scholar']) {
    test(
      '$kind initialization never exposes a partial failed snapshot',
      () async {
        final loader = MutableLoader();
        final book = BookReferenceService(assetLoader: loader);
        final scholar = MohdithReferenceService(assetLoader: loader);
        Future<void> initialize() =>
            kind == 'book' ? book.initialize() : scholar.initialize();
        await expectLater(initialize(), throwsA(anything));
        await expectLater(initialize(), throwsA(anything));
        expect(loader.calls, 2);
        loader.data = '[{"key":"2","value":"complete"}]';
        await initialize();
        if (kind == 'book') {
          expect(await book.getBookById('1'), isNull);
          expect(await book.countBooks(), 1);
        } else {
          expect(await scholar.getMohdithById('1'), isNull);
          expect(await scholar.countMohdith(), 1);
        }
        book.dispose();
        scholar.dispose();
      },
    );
  }
  for (final header in <String?>[
    'Wed, 21 Oct 2026 07:28:00 GMT',
    '60',
    null,
    'invalid',
    '-1',
  ]) {
    test(
      '429 preserves rate-limit exception for Retry-After $header',
      () async {
        final client = DorarHttpClient(
          client: MockClient(
            (_) async =>
                http.Response('', 429, headers: {'retry-after': ?header}),
          ),
        );
        await expectLater(
          client.get('https://dorar.net'),
          throwsA(
            isA<DorarRateLimitException>().having(
              (error) => error.resetAt,
              'reset time',
              header == 'Wed, 21 Oct 2026 07:28:00 GMT'
                  ? DateTime.utc(2026, 10, 21, 7, 28)
                  : isNotNull,
            ),
          ),
        );
        client.dispose();
      },
    );
  }
  test('category labels and split judgment values retain all source text', () {
    final info = HadithParser.parseHadithInfo(
      parseFragment(
        '<div><strong><span>الراوي:</span><span>أبو هريرة</span></strong><strong><span>خلاصة حكم المحدث:</span><span style="background-color:#e8f5e9">صحيح</span> الإسناد <span>ولم يخرجه</span></strong></div>',
      ).children.first,
    );
    expect(info.rawi, 'أبو هريرة');
    expect(info.explainGrade, 'صحيح الإسناد ولم يخرجه');
    expect(info.explainGradeTone, VerdictTone.positive);
  });
  for (final color in ['#e8f5e9', '#FFB6C1', '#e8 f5e9', 'rgb(23 2,245,233)']) {
    test('sibling judgment extracts value and validates color $color', () {
      final info = HadithParser.parseHadithInfo(
        parseFragment(
          '<div><span>خلاصة حكم المحدث:</span> <span style="background-color:$color">الحكم</span> | <span>المصدر:</span> كتاب</div>',
        ).children.first,
      );
      expect(info.explainGrade, 'الحكم');
      expect(info.book, 'كتاب');
      expect(
        info.explainGradeTone,
        color == '#e8f5e9'
            ? VerdictTone.positive
            : color == '#FFB6C1'
            ? VerdictTone.negative
            : VerdictTone.unmarked,
      );
    });
  }
  test('refresh retains post-baseline IDs and historical names from shipped assets', () async {
    final root = Directory.current;
    final scratch = await Directory.systemTemp.createTemp('reference-refresh-');
    addTearDown(() => scratch.delete(recursive: true));
    for (final path in [
      'assets/data/book.json',
      'assets/data/mohdith.json',
      'assets/database/rawi.db',
      for (final name in ['search_0', 'rawi_0', 'rawi_1', 'rawi_2', 'rawi_3'])
        'test/fixtures/upstream/$name.json',
    ]) {
      final target = File('${scratch.path}/$path');
      await target.parent.create(recursive: true);
      await File(path).copy(target.path);
    }
    for (final name in ['book', 'mohdith']) {
      final file = File('${scratch.path}/assets/data/$name.json');
      final rows = jsonDecode(await file.readAsString()) as List;
      rows.add({
        'key': '999999999',
        'value': 'retained',
        'historicalNames': ['older'],
        'currentSelectable': true,
      });
      await file.writeAsString(jsonEncode(rows));
    }
    final priorDatabase = sqlite3.open(
      '${scratch.path}/assets/database/rawi.db',
    );
    priorDatabase.execute('INSERT INTO rawi VALUES (?, ?, ?)', [
      999999999,
      'retained',
      'retained',
    ]);
    priorDatabase.close();
    final result = await Process.run(Platform.resolvedExecutable, [
      '--packages=${root.path}/.dart_tool/package_config.json',
      '${root.path}/tool/refresh_references.dart',
      '${scratch.path}/candidate',
    ], workingDirectory: scratch.path);
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    for (final name in ['book', 'mohdith']) {
      final rows = jsonDecode(
        await File('${scratch.path}/candidate/$name.json').readAsString(),
      ) as List;
      final retained = rows.cast<Map<String, dynamic>>().singleWhere(
        (r) => r['key'] == '999999999',
      );
      expect(retained['value'], 'retained');
      expect(retained['historicalNames'], ['older']);
      expect(retained['currentSelectable'], false);
    }
    final candidateDatabase = sqlite3.open('${scratch.path}/candidate/rawi.db');
    try {
      expect(
        candidateDatabase.select('SELECT value FROM rawi WHERE key = ?', [
          999999999,
        ]).single['value'],
        'retained',
      );
    } finally {
      candidateDatabase.close();
    }
  });
}
