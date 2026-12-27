/// Utilities for searching and matching Arabic text.
///
/// Provides normalization functions that:
/// - Remove diacritics (تشكيل)
/// - Normalize different forms of the same letter
/// - Enable fuzzy matching for user queries
library;

import '../models/source_content.dart';

/// Check if a text contains a query using fuzzy Arabic matching.
///
/// Both [text] and [query] are normalized before comparison,
/// making the search diacritic-insensitive and more forgiving.
///
/// Example:
/// ```dart
/// fuzzyMatch('أبو هُرَيْرَة', 'ابو هريره'); // Returns: true
/// fuzzyMatch('محمد بن عبدالله', 'محمد'); // Returns: true
/// fuzzyMatch('علي بن أبي طالب', 'عثمان'); // Returns: false
/// ```
bool fuzzyMatch(String text, String query) {
  final normalizedText = normalizeArabicSearch(text.toLowerCase());
  final normalizedQuery = normalizeArabicSearch(query.toLowerCase());
  return normalizedText.contains(normalizedQuery);
}

/// Normalize Arabic text for searching by removing diacritics and
/// normalizing letter variations.
///
/// This function:
/// - Removes harakat (تشكيل): َ ُ ِ ّ ً ٌ ٍ ْ
/// - Normalizes Alef variations: أ إ آ → ا
/// - Normalizes Ya variations: ى → ي
/// - Normalizes Ta Marbuta: ة → ه
///
/// Example:
/// ```dart
/// normalizeArabicSearch('مُحَمَّد'); // Returns: 'محمد'
/// normalizeArabicSearch('إبراهيم'); // Returns: 'ابراهيم'
/// ```
String normalizeArabicSearch(String text) {
  final normalized = StringBuffer();
  for (final rune in text.runes) {
    final folded = _foldRune(rune);
    if (folded != null) normalized.writeCharCode(folded);
  }
  return normalized.toString();
}

/// The search form of one character, or null when search ignores it.
int? _foldRune(int rune) => switch (rune) {
  // Harakat, superscript alef and Quranic marks.
  >= 0x064B && <= 0x065F || 0x0670 || >= 0x06D6 && <= 0x06ED => null,
  // Tatweel.
  0x0640 => null,
  // Direction marks.
  0x061C ||
  0x200E ||
  0x200F ||
  >= 0x202A && <= 0x202E ||
  >= 0x2066 && <= 0x2069 => null,
  // أ إ آ ٱ → ا
  0x0623 || 0x0625 || 0x0622 || 0x0671 => 0x0627,
  // ى → ي
  0x0649 => 0x064A,
  // ة → ه
  0x0629 => 0x0647,
  _ => rune,
};

/// Finds where [query] appears in [text], as ranges in the original [text].
///
/// Matching ignores what [normalizeArabicSearch] ignores, plus letter case and
/// the width of spaces and line breaks. The ranges cover the original
/// characters with their diacritics, so a highlight needs no edited copy of the
/// text. The query is matched as one phrase.
///
/// Example:
/// ```dart
/// final ranges = findArabicMatches('إِنَّمَا الأعْمَالُ', 'الاعمال');
/// print(ranges.single.extract('إِنَّمَا الأعْمَالُ')); // الأعْمَالُ
/// ```
List<TextRange> findArabicMatches(String text, String query) {
  final needle = _searchForm(query.trim()).text;
  if (needle.isEmpty) return const [];
  final (text: haystack, :starts) = _searchForm(text);
  final matches = <TextRange>[];
  var from = 0;
  while (true) {
    final found = haystack.indexOf(needle, from);
    if (found < 0) return List.unmodifiable(matches);
    from = found + needle.length;
    matches.add(
      TextRange(
        starts[found],
        from < starts.length ? starts[from] : text.length,
      ),
    );
  }
}

/// The searchable form of [text], with the original offset of each code unit.
({String text, List<int> starts}) _searchForm(String text) {
  final normalized = StringBuffer();
  final starts = <int>[];
  var offset = 0;
  var afterSpace = false;
  for (final rune in text.runes) {
    final original = String.fromCharCode(rune);
    final isSpace = original.trim().isEmpty;
    if (!isSpace || !afterSpace) {
      final folded = isSpace ? 0x20 : _foldRune(rune);
      if (folded != null) {
        final written = String.fromCharCode(folded).toLowerCase();
        normalized.write(written);
        starts.addAll(List.filled(written.length, offset));
        afterSpace = isSpace;
      }
    }
    offset += original.length;
  }
  return (text: normalized.toString(), starts: starts);
}

/// Calculate a simple similarity score between two Arabic strings.
///
/// Returns a value between 0.0 (completely different) and 1.0 (identical).
/// Uses normalized text for comparison.
///
/// This is a basic implementation based on substring matching.
/// More sophisticated algorithms (like Levenshtein distance) can be added later.
///
/// Example:
/// ```dart
/// similarityScore('محمد', 'محمد'); // Returns: 1.0
/// similarityScore('أبو بكر', 'ابو بكر'); // Returns: 1.0 (normalized match)
/// similarityScore('علي', 'عمر'); // Returns: 0.0
/// ```
double similarityScore(String text1, String text2) {
  final normalized1 = normalizeArabicSearch(text1.toLowerCase());
  final normalized2 = normalizeArabicSearch(text2.toLowerCase());

  if (normalized1 == normalized2) {
    return 1.0;
  }

  if (normalized1.isEmpty || normalized2.isEmpty) {
    return 0.0;
  }

  // Simple substring-based similarity
  if (normalized1.contains(normalized2) || normalized2.contains(normalized1)) {
    final shorter = normalized1.length < normalized2.length
        ? normalized1.length
        : normalized2.length;
    final longer = normalized1.length > normalized2.length
        ? normalized1.length
        : normalized2.length;
    return shorter / longer;
  }

  return 0.0;
}
