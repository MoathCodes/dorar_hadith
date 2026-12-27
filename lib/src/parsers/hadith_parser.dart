import 'package:html/dom.dart' as dom;

import '../models/hadith_category.dart';
import '../constants/verdict_tone.dart';
import 'verdict_tone_parser.dart';

/// Display prefix cleanup. Source text and HTML must remain untouched.
enum HadithTextCleanMode {
  /// Site/API text search listings: strip leading `N -` numbering only.
  search,

  /// Topic listings, by-id / similar / alternate / usul: strip `-` / `- :` prefixes.
  detail,
}

/// Utilities for parsing hadith information from HTML DOM elements.
///
/// This replicates the parsing logic from the Node.js version's
/// `parseHadithInfo.js` and `parseHadithCategories.js` files.
class HadithParser {
  HadithParser._();

  /// Remove only a verified leading display prefix.
  ///
  /// - [HadithTextCleanMode.search]: leading result numbering.
  /// - [HadithTextCleanMode.detail]: leading dash/colon separator.
  static String cleanHadithText(String text, HadithTextCleanMode mode) {
    switch (mode) {
      case HadithTextCleanMode.search:
        return text.replaceAll(RegExp(r'^\s*\d+\s+-\s*'), '').trim();
      case HadithTextCleanMode.detail:
        return text.replaceAll(RegExp(r'^\s*-\s*:?\s*'), '').trim();
    }
  }

  /// Extract alternate hadith URL from DOM element.
  ///
  /// Looks for a link ending with `?alts=1` which indicates alternate sahih hadith.
  static String? getAlternateHadithUrl(dom.Element element) {
    final anchor = element.querySelector('a[href\$="?alts=1"]');
    return anchor?.attributes['href'];
  }

  /// Extract hadith ID from DOM element.
  ///
  /// Gets the hadith ID from the `tag` attribute of an anchor element.
  /// This is used to construct URLs for similar/alternate/usul hadiths.
  static String? getHadithId(dom.Element element) {
    final anchor = element.querySelector('a[tag]');
    return anchor?.attributes['tag'] ??
        element
            .querySelector('[data-name="hadith"][data-pk]')
            ?.attributes['data-pk'];
  }

  /// Extract similar hadith URL from DOM element.
  ///
  /// Looks for a link ending with `?sims=1` which indicates similar hadiths.
  static String? getSimilarHadithUrl(dom.Element element) {
    final anchor = element.querySelector('a[href\$="?sims=1"]');
    return anchor?.attributes['href'];
  }

  /// Extract usul hadith URL from DOM element.
  ///
  /// Looks for `/h/{id}?osoul=1`, or the older `/h/{id}/osoul` that some pages
  /// still link to.
  static String? getUsulHadithUrl(dom.Element element) {
    final anchor = element.querySelector(
      'a[href\$="?osoul=1"], a[href\$="/osoul"]',
    );
    return anchor?.attributes['href'];
  }

  /// Parse thematic categories (التصنيف الموضوعي) from a hadith block.
  ///
  /// Extracts category links matching `/hadith-category/cat/{id}` pattern.
  /// This matches the Node.js `parseHadithCategories()` function.
  ///
  /// Returns a list of [HadithCategory] with id and name.
  static List<HadithCategory> parseHadithCategories(dom.Element container) {
    final links = container.querySelectorAll(
      'a[href*="/hadith-category/cat/"]',
    );
    final categories = <HadithCategory>[];

    for (final link in links) {
      final href = link.attributes['href'] ?? '';
      final match = RegExp(r'/hadith-category/cat/([^/?#]+)').firstMatch(href);
      final id = match?.group(1)?.trim();
      final name = link.text.trim();
      if (id != null && id.isNotEmpty && name.isNotEmpty) {
        categories.add(HadithCategory(id: id, name: name));
      }
    }

    return categories;
  }

  /// Parse hadith metadata from a DOM element.
  ///
  /// Extracts all hadith information (rawi, mohdith, book, etc.) from
  /// the DOM structure used by Dorar.net's HTML responses.
  ///
  /// Fields are scoped by observed source labels, including optional legacy layouts.
  static ParsedHadithInfo parseHadithInfo(dom.Element infoElement) {
    final result = ParsedHadithInfo();

    // Map of field names to their Arabic labels
    final labelsMap = {
      'rawi': 'الراوي',
      'mohdith': 'المحدث',
      'book': 'المصدر',
      'numberOrPage': 'الصفحة أو الرقم',
      'grade': 'درجة الحديث',
      'explainGrade': 'خلاصة حكم المحدث',
      'takhrij': 'التخريج',
    };

    // Match labels in their own scoped nodes, never by color or position.
    final labels = labelsMap.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    for (final strong in infoElement.querySelectorAll('strong')) {
      final label = _normalizeText(strong.text);
      for (final entry in labels) {
        if (label.contains(entry.value)) {
          final separator = strong.text.indexOf(':');
          final value = separator >= 0
              ? strong.text.substring(separator + 1)
              : strong.text.substring(
                  strong.text.indexOf(entry.value) + entry.value.length,
                );
          result._setField(entry.key, value.trim());
          if (entry.key == 'grade' || entry.key == 'explainGrade') {
            result._setTone(entry.key, parseVerdictTone(strong));
          }
          break;
        }
      }
    }
    // Quick API and embedded headers put the label and value in sibling nodes.
    for (final entry in labels) {
      if (result._field(entry.key).isNotEmpty) continue;
      final candidates = infoElement
          .querySelectorAll('span')
          .where(
            (node) =>
                RegExp('^\\s*${RegExp.escape(entry.value)}\\s*:\\s*\$')
                    .hasMatch(node.text),
          )
          .toList();
      for (final node in candidates) {
        final text = StringBuffer();
        final values = <dom.Element>[];
        final siblings = node.parentNode?.nodes ?? <dom.Node>[];
        for (final sibling in siblings.skip(siblings.indexOf(node) + 1)) {
          if (sibling is dom.Element) {
            if (labels.any(
              (label) =>
                  RegExp('^\\s*${RegExp.escape(label.value)}\\s*:')
                      .hasMatch(sibling.text),
            )) {
              break;
            }
            values.add(sibling);
          }
          if (sibling is dom.Element || sibling is dom.Text) {
            text.write(sibling.text);
          }
        }
        result._setField(
          entry.key,
          text.toString().replaceFirst(RegExp(r'[|\s]+$'), '').trim(),
        );
        if (entry.key == 'grade' || entry.key == 'explainGrade') {
          result._setTone(
            entry.key,
            candidates.length == 1
                ? parseVerdictTone(node, values: values)
                : VerdictTone.unmarked,
          );
        }
      }
    }
    // Retain the text fallback for layouts without identifiable label nodes.
    for (final entry in labels) {
      if (result._field(entry.key).isNotEmpty) continue;
      final plain = infoElement.text;
      final pattern = RegExp(
        '${RegExp.escape(entry.value)}\\s*:\\s*([\\s\\S]*?)(?=\\s*(?:${labels.map((e) => RegExp.escape(e.value)).join('|')})\\s*:'
        r'|$)',
      );
      final match = pattern.firstMatch(plain);
      if (match != null) {
        result._setField(
          entry.key,
          match[1]!.replaceFirst(RegExp(r'[|\s]+$'), '').trim(),
        );
      }
    }

    // Extract mohdithId from link attribute
    final mohdithLink = infoElement.querySelector('a[view-card="mhd"]');
    if (mohdithLink != null) {
      final cardLink = mohdithLink.attributes['card-link'];
      if (cardLink != null) {
        final match = RegExp(r'\d+').firstMatch(cardLink);
        result.mohdithId = match?.group(0);
      }
    }

    // Extract bookId from link attribute
    final bookLink = infoElement.querySelector('a[view-card="book"]');
    if (bookLink != null) {
      final cardLink = bookLink.attributes['card-link'];
      if (cardLink != null) {
        final match = RegExp(r'\d+').firstMatch(cardLink);
        result.bookId = match?.group(0);
      }
    }

    // Extract sharhId (filter out '0' which means no sharh)
    final sharhElement = infoElement.querySelector('a[xplain]');
    if (sharhElement != null) {
      final sharhId = sharhElement.attributes['xplain'];
      if (sharhId != null && sharhId != '0') {
        result.sharhId = sharhId;
      }
    }

    // If grade is empty but explainGrade has a value, use explainGrade for grade.
    // This is because dorar.net only shows "خلاصة حكم المحدث" (explainGrade)
    // in some search results. Matches the Node.js fallback behavior.
    if (result.grade.isEmpty && result.explainGrade.isNotEmpty) {
      result.grade = result.explainGrade;
      result.gradeTone = result.explainGradeTone;
    }

    return result;
  }

  /// Normalize text for label matching.
  ///
  /// Splits on ":" and removes "|" characters, matching the Node.js implementation.
  static String _normalizeText(String text) {
    return text.split(':')[0].replaceAll('|', '').trim();
  }
}

/// Parsed hadith metadata extracted from HTML structure.
class ParsedHadithInfo {
  String rawi = '';
  String mohdith = '';
  String book = '';
  String numberOrPage = '';
  String grade = '';
  String explainGrade = '';
  VerdictTone gradeTone = VerdictTone.unmarked;
  VerdictTone explainGradeTone = VerdictTone.unmarked;
  final _toneNodeCounts = <String, int>{};

  // Mirrors DetailedHadith.hukm; lightweight records use gradeTone directly.
  VerdictTone get verdictTone =>
      explainGrade.trim().isNotEmpty ? explainGradeTone : gradeTone;
  String takhrij = '';
  String? mohdithId;
  String? bookId;
  String? sharhId;

  @override
  String toString() {
    return 'ParsedHadithInfo('
        'rawi: $rawi, '
        'mohdith: $mohdith, '
        'book: $book, '
        'grade: $grade'
        ')';
  }

  String _field(String name) => switch (name) {
    'rawi' => rawi,
    'mohdith' => mohdith,
    'book' => book,
    'numberOrPage' => numberOrPage,
    'grade' => grade,
    'explainGrade' => explainGrade,
    'takhrij' => takhrij,
    _ => '',
  };

  void _setTone(String fieldName, VerdictTone tone) {
    final count = _toneNodeCounts.update(
      fieldName,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    if (count > 1) tone = VerdictTone.unmarked;
    switch (fieldName) {
      case 'grade':
        gradeTone = tone;
      case 'explainGrade':
        explainGradeTone = tone;
    }
  }

  /// Internal helper to set field values by name
  void _setField(String fieldName, String value) {
    switch (fieldName) {
      case 'rawi':
        rawi = value;
        break;
      case 'mohdith':
        mohdith = value;
        break;
      case 'book':
        book = value;
        break;
      case 'numberOrPage':
        numberOrPage = value;
        break;
      case 'grade':
        grade = value;
        break;
      case 'explainGrade':
        explainGrade = value;
        break;
      case 'takhrij':
        takhrij = value;
        break;
    }
  }
}
