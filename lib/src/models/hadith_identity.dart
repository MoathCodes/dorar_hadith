import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../utils/hadith_rulings.dart';
import 'hadith.dart';

/// Keys for bookmarks, and comparison between two copies of a record.
extension HadithIdentity on HadithBase {
  /// A key that stays the same between app runs, Dart versions and platforms.
  ///
  /// It is Dorar's own id when the record has one. The quick API has no ids, so
  /// those records get a SHA-256 of their scholar, book, number, narrator and
  /// text. One book can quote two scholars' rulings on the same narration.
  String get recordKey {
    if (this case DetailedHadith(:final hadithId?) when hadithId.isNotEmpty) {
      return hadithId;
    }
    final fields = jsonEncode([mohdith, book, numberOrPage, rawi, hadith]);
    return 'sha256:${sha256.convert(utf8.encode(fields))}';
  }

  /// Keys that apps built before [recordKey] existed, for finding old bookmarks.
  ///
  /// They leave out the scholar, so two rulings on one narration share a key.
  /// The last part is [String.hashCode], which Dart may change between
  /// versions. If you also saved the record, compare its [recordKey] instead.
  List<String> get legacyRecordKeys => [
    if (this is! DetailedHadith || recordKey.startsWith('sha256:'))
      '$book|$numberOrPage|$rawi|${hadith.hashCode}',
  ];

  /// Whether [key] was saved for this record, by this version or an older one.
  bool matchesRecordKey(String key) =>
      key == recordKey || legacyRecordKeys.contains(key);
}

extension DetailedHadithComparison on DetailedHadith {
  /// Whether [other] would show the reader the same narration, source and
  /// rulings. An explanation often repeats the record it was opened from.
  bool hasSameContentAs(DetailedHadith other) {
    final sameId = hadithId?.isNotEmpty == true && hadithId == other.hadithId;
    final located = hasSourceValue(book) && hasSourceValue(numberOrPage);
    return (sameId || located) &&
        hadith == other.hadith &&
        rawi == other.rawi &&
        mohdith == other.mohdith &&
        book == other.book &&
        numberOrPage == other.numberOrPage &&
        grade == other.grade &&
        explainGrade == other.explainGrade;
  }
}
