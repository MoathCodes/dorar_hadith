import 'dart:io';

import 'package:test/test.dart';

import '../../tool/check_versions.dart';

const files = [
  'pubspec.yaml',
  'CHANGELOG.md',
  'README.md',
  'README_AR.md',
  '.github/locks/dorar_hadith_flutter.lock',
  'dorar_hadith_flutter/pubspec.yaml',
  'dorar_hadith_flutter/CHANGELOG.md',
  'dorar_hadith_flutter/README.md',
  'dorar_hadith_flutter/README_AR.md',
  'dorar_hadith_flutter/example/pubspec.yaml',
  'dorar_hadith_flutter/example/README.md',
];

void main() {
  late Directory copy;
  final version = packageVersion('.');
  setUp(() {
    copy = Directory.systemTemp.createTempSync('versions');
    final guides = Directory('doc')
        .listSync()
        .whereType<File>()
        .map((file) => 'doc/${file.uri.pathSegments.last}');
    for (final path in [...files, ...guides]) {
      File('${copy.path}/$path').parent.createSync(recursive: true);
      File(path).copySync('${copy.path}/$path');
    }
  });
  tearDown(() => copy.deleteSync(recursive: true));

  test('the repository agrees with itself', () {
    expect(versionProblems('.'), isEmpty);
    expect(versionProblems(copy.path), isEmpty);
  });

  for (final path in files) {
    test('notices an old version in $path', () {
      final file = File('${copy.path}/$path');
      file.writeAsStringSync(
        file.readAsStringSync().replaceAll(version, '0.1.2'),
      );
      expect(versionProblems(copy.path), isNotEmpty);
    });
  }

  test('notices a missing migration guide', () {
    for (final file in Directory('${copy.path}/doc').listSync()) {
      if (file.path.contains('MIGRATION_')) file.deleteSync();
    }
    expect(versionProblems(copy.path), isNotEmpty);
  });
}
