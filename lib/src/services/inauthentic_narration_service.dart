import 'package:html/dom.dart' as dom;

import '../http/cached_transport.dart';
import '../http/endpoints.dart';
import '../models/api_response.dart';
import '../models/hadith.dart';
import '../models/inauthentic_narration.dart';
import '../models/result_details.dart';
import '../models/search_metadata.dart';
import '../models/source_content.dart';
import '../parsers/collection_parser.dart';
import '../parsers/document_parser.dart';
import '../parsers/html_helper.dart';
import '../parsers/record_parser.dart';
import '../utils/exceptions.dart';
import '../utils/validators.dart';

/// Dorar's «أحاديث منتشرة لا تصح»: widespread sayings ruled not authentic.
class InauthenticNarrationService {
  InauthenticNarrationService({required this._transport});
  static const pageSize = 15;
  static const _entries = 'article [data-name="hadith"][data-pk]';
  final CachedDorarTransport _transport;

  /// One page of the list, in Dorar's order. The site has no search for it.
  Future<ApiResponse<List<InauthenticNarration>>> browse({
    int page = 1,
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) async {
    Validators.validatePage(page);
    final source = await _get(DorarEndpoints.inauthenticNarrations(page));
    final document = HtmlHelper.parseHtml(source.body);
    final parsed = parseCollection(
      document.querySelectorAll(_entries),
      (entry, _) => _parse(entry, source),
      policy: parsePolicy,
      stage: 'inauthenticNarrations',
      recordId: (entry) => entry.attributes['data-pk'],
    );
    final last = document
        .querySelector('.pagination a[rel="last"]')
        ?.attributes['href'];
    final lastPage = last == null
        ? null
        : int.tryParse(Uri.parse(last).queryParameters['page'] ?? '');
    final hasNext = document.querySelector('.pagination a[rel="next"]') != null;
    return ApiResponse(
      data: parsed.items,
      metadata: SearchMetadata(
        length: parsed.items.length,
        currentPageCount: parsed.items.length,
        page: page,
        // The last page links to no page after itself.
        totalPages: lastPage ?? (hasNext ? null : page),
        hasNextPage: hasNext,
        hasPrevPage: page > 1,
        isCached: source.provenance.isCached,
        provenance: source.provenance,
        diagnostics: parsed.diagnostics,
        pagination: PageMetadata(
          page: page,
          pageSize: pageSize,
          displayedTotalPages: lastPage ?? (hasNext ? null : page),
          hasNextPage: hasNext,
          nextPageEvidence: NextPageEvidence.upstreamNavigation,
        ),
      ),
    );
  }

  Future<InauthenticNarration> getById(String id) async {
    final source = await _get(DorarEndpoints.inauthenticNarration(id));
    return _entry(id, HtmlHelper.parseHtml(source.body), source);
  }

  /// The authentic hadiths Dorar offers in place of entry [id].
  Future<ApiResponse<AuthenticAlternatives>> getAlternatives(
    String id, {
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) async {
    final source = await _get(
      '${DorarEndpoints.inauthenticNarration(id)}?alts=1',
    );
    final document = HtmlHelper.parseHtml(source.body);
    final entry = _entry(id, document, source);
    final parsed = parseCollection(
      document.querySelectorAll('div.border-bottom'),
      (block, _) => RecordParser.parse(
        block,
        sourceUri: source.provenance.sourceUri,
      ).copyWith(provenance: source.provenance),
      policy: parsePolicy,
      stage: 'authenticAlternatives',
    );
    return ApiResponse(
      data: AuthenticAlternatives(
        source: entry,
        hadiths: List<DetailedHadith>.unmodifiable(parsed.items),
      ),
      metadata: SearchMetadata(
        length: parsed.items.length,
        isCached: source.provenance.isCached,
        provenance: source.provenance,
        diagnostics: parsed.diagnostics,
      ),
    );
  }

  Future<SourceResponse> _get(String url) => _transport.get(
    url,
    endpoint: 'inauthenticNarrations',
    accepts: (body) =>
        HtmlHelper.parseHtml(body).querySelector(_entries) != null,
  );

  InauthenticNarration _entry(
    String id,
    dom.Document document,
    SourceResponse source,
  ) {
    for (final entry in document.querySelectorAll(_entries)) {
      if (entry.attributes['data-pk'] != id) continue;
      try {
        return _parse(entry, source);
      } on FormatException catch (error) {
        throw DorarParseException(
          'Invalid entry: ${error.message}',
          details: {'id': id},
          cause: error,
        );
      }
    }
    throw DorarParseException('Requested entry not found', details: {'id': id});
  }

  InauthenticNarration _parse(dom.Element heading, SourceResponse source) {
    final id = heading.attributes['data-pk']!;
    final article = heading.parent!;
    final ruling = article.querySelector('[data-name="degree"]')?.text.trim();
    final content = DocumentParser.parse(
      heading.innerHtml,
      sourceUri: source.provenance.sourceUri,
      defaultKind: BlockKind.narration,
    );
    final text = content.plainText
        .replaceFirst(RegExp(r'^\s*\d*\s*-\s*'), '')
        .trim();
    // An entry without its ruling could be read as an authentic hadith.
    if (text.isEmpty || ruling == null || ruling.isEmpty) {
      throw const FormatException('Missing narration or ruling');
    }
    return InauthenticNarration(
      id: id,
      text: text,
      ruling: ruling,
      uri: Uri.parse('${DorarEndpoints.baseUrl}/fake-hadith/$id'),
      content: content,
      hasAuthenticAlternative:
          article.querySelector('a[href\$="?alts=1"]') != null,
      provenance: source.provenance,
    );
  }
}
