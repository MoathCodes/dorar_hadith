import 'dart:convert';
import 'dart:io';

/// Fails when any place that states the packages' version disagrees with
/// `pubspec.yaml`.
///
///     dart tool/check_versions.dart               # files only
///     dart tool/check_versions.dart --published   # also compares with pub.dev
Future<void> main(List<String> args) async {
  final problems = versionProblems('.');
  if (args.contains('--published')) {
    final version = packageVersion('.');
    for (final package in ['dorar_hadith', 'dorar_hadith_flutter']) {
      final published = await _publishedVersion(package);
      if (_compare(version, published) < 0) {
        problems.add(
          'pubspec.yaml says $version but pub.dev already has $package '
          '$published: the published source is missing from this branch',
        );
      }
    }
  }
  if (problems.isEmpty) {
    stdout.writeln('Every version is ${packageVersion('.')}.');
    return;
  }
  problems.forEach(stderr.writeln);
  exitCode = 1;
}

String packageVersion(String root) => RegExp(
  r'^version: (\S+)$',
  multiLine: true,
).firstMatch(File('$root/pubspec.yaml').readAsStringSync())![1]!;

/// One line for each place that disagrees with the core `pubspec.yaml`.
List<String> versionProblems(String root) {
  final version = packageVersion(root);
  final problems = <String>[];

  /// Every match of [pattern] in [path] must hold [version], and there must be
  /// at least [atLeast]: a reworded sentence must not switch the check off.
  void expectVersion(String path, String pattern, {int atLeast = 1}) {
    final file = File('$root/$path');
    if (!file.existsSync()) {
      problems.add('$path is missing');
      return;
    }
    final text = file.readAsStringSync().replaceAll('\r\n', '\n');
    final found = [
      for (final match in RegExp(pattern, multiLine: true).allMatches(text))
        match[1]!,
    ];
    if (found.length < atLeast) {
      problems.add('$path no longer states the version ($pattern)');
    }
    for (final other in found.where((other) => other != version).toSet()) {
      problems.add('$path says $other, but pubspec.yaml says $version');
    }
  }

  const number = r'(\d+\.\d+\.\d+)';
  const constraint = 'dorar_hadith(?:_flutter)?: \\^$number';
  final parts = version.split('.');
  final migration = 'MIGRATION_${parts[0]}_${parts[1]}_0.md';

  expectVersion('dorar_hadith_flutter/pubspec.yaml', '^version: $number\$');
  expectVersion('dorar_hadith_flutter/pubspec.yaml', constraint);
  expectVersion(
    'dorar_hadith_flutter/example/pubspec.yaml',
    constraint,
    atLeast: 2,
  );
  expectVersion(
    '.github/locks/dorar_hadith_flutter.lock',
    '^  dorar_hadith:\\n(?:    .*\\n)*?    version: "$number"',
  );
  for (final folder in ['', 'dorar_hadith_flutter/']) {
    // The newest released heading; an "Unreleased" one can sit above it.
    expectVersion(
      '${folder}CHANGELOG.md',
      '(?<![\\s\\S]^## \\d[\\s\\S]*)^## $number',
    );
    expectVersion('${folder}README.md', 'Version $number');
    expectVersion('${folder}README_AR.md', 'الإصدار $number');
    for (final readme in ['README.md', 'README_AR.md']) {
      expectVersion('$folder$readme', constraint, atLeast: 0);
      final file = File('$root/$folder$readme');
      if (file.existsSync() && !file.readAsStringSync().contains(migration)) {
        problems.add('$folder$readme does not link to doc/$migration');
      }
    }
  }
  expectVersion(
    'dorar_hadith_flutter/example/README.md',
    constraint,
    atLeast: 2,
  );
  expectVersion('doc/$migration', constraint, atLeast: 2);
  return problems;
}

Future<String> _publishedVersion(String package) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.https('pub.dev', '/api/packages/$package'),
    );
    final response = await request.close();
    if (response.statusCode != 200) {
      throw HttpException('pub.dev answered ${response.statusCode}');
    }
    final json = jsonDecode(await utf8.decodeStream(response)) as Map;
    return (json['latest'] as Map)['version'] as String;
  } finally {
    client.close();
  }
}

int _compare(String a, String b) {
  List<int> parts(String version) =>
      version.split(RegExp('[-+]')).first.split('.').map(int.parse).toList();
  final left = parts(a), right = parts(b);
  for (var i = 0; i < 3; i++) {
    if (left[i] != right[i]) return left[i].compareTo(right[i]);
  }
  return 0;
}
