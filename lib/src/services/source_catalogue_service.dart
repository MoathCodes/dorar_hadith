import 'package:html/dom.dart' as dom;

import '../http/cached_transport.dart';
import '../http/endpoints.dart';
import '../models/api_response.dart';
import '../models/result_details.dart';
import '../models/search_metadata.dart';
import '../models/source_catalogue.dart';
import '../models/source_content.dart';
import '../parsers/collection_parser.dart';
import '../parsers/html_helper.dart';

/// The books and scholars Dorar says its hadith encyclopedia relies on.
///
/// Each call downloads one complete list, up to 1.4 MB, and caches it for 30
/// days. Call them when the reader opens such a page, not at startup.
class SourceCatalogueService {
  SourceCatalogueService({required this._transport});
  final CachedDorarTransport _transport;

  /// «الطبعات المعتمدة»: the editions that hadith page numbers refer to.
  Future<ApiResponse<List<SourceEdition>>> getHadithEditions({
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) => _list(
    DorarEndpoints.hadithEditions,
    'hadithEditions',
    _edition,
    parsePolicy,
  );

  /// «مراجع شروح الأحاديث»: the books the explanations are drawn from.
  Future<ApiResponse<List<SourceEdition>>> getExplanationSources({
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) => _list(
    DorarEndpoints.explanationSources,
    'explanationSources',
    _edition,
    parsePolicy,
  );

  /// «تراجم المحدثين»: short biographies of the scholars it cites.
  Future<ApiResponse<List<ScholarBiography>>> getScholarBiographies({
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) =>
      _list(DorarEndpoints.scholarBiographies, 'scholarBiographies', (article) {
        final biography = article.querySelector('.d-block')?.text.trim() ?? '';
        if (biography.isEmpty) throw const FormatException('Missing biography');
        return ScholarBiography(name: _title(article), biography: biography);
      }, parsePolicy);

  Future<ApiResponse<List<T>>> _list<T>(
    String url,
    String endpoint,
    T Function(dom.Element) parse,
    ParsePolicy policy,
  ) async {
    const entries = 'article.border-bottom';
    final source = await _transport.get(
      url,
      endpoint: endpoint,
      ttl: const Duration(days: 30),
      accepts: (body) =>
          HtmlHelper.parseHtml(body).querySelector('$entries > h5') != null,
    );
    final parsed = parseCollection(
      HtmlHelper.parseHtml(source.body).querySelectorAll(entries),
      (article, _) => parse(article),
      policy: policy,
      stage: endpoint,
    );
    return ApiResponse(
      data: parsed.items,
      metadata: SearchMetadata(
        length: parsed.items.length,
        isCached: source.provenance.isCached,
        provenance: source.provenance,
        diagnostics: parsed.diagnostics,
      ),
    );
  }

  static SourceEdition _edition(dom.Element article) {
    final fields = <String, String>{};
    for (final field in article.querySelectorAll('strong')) {
      final separator = field.text.indexOf(':');
      if (separator < 0) continue;
      fields[field.text.substring(0, separator).trim()] = field.text
          .substring(separator + 1)
          .trim();
    }
    String value(String label) =>
        fields[label] ?? (throw FormatException('Missing field: $label'));
    return SourceEdition(
      title: _title(article),
      author: value('المؤلف'),
      editor: value('المحقق'),
      publisher: value('الناشر'),
      edition: value('الطبعة'),
      year: EditionDate.parse(value('سنة الطبع')),
    );
  }

  /// The heading without its list number and closing full stop: `2- الاسم.`
  static String _title(dom.Element article) {
    final title = (article.querySelector('h5')?.text ?? '')
        .trim()
        .replaceFirst(RegExp(r'^\d+\s*-\s*'), '')
        .replaceFirst(RegExp(r'\s*\.$'), '');
    if (title.isEmpty) throw const FormatException('Missing title');
    return title;
  }
}
