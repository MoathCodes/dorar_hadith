import '../utils/validators.dart';
import 'query_serializer.dart';

/// API endpoints and URL builders for Dorar.net
class DorarEndpoints {
  /// Base URL for Dorar.net
  static const String baseUrl = 'https://dorar.net';

  /// Base URL for Dorar.net website
  static const String siteUrl = 'https://www.dorar.net';

  DorarEndpoints._();

  // ============================================================================
  // Hadith Endpoints
  // ============================================================================

  /// Get alternate sahih hadith by ID
  static String alternateHadith(String hadithId) {
    return '$siteUrl/h/$hadithId?alts=1';
  }

  /// Get book information by ID.
  ///
  /// Response body is a JSON-encoded HTML **string** (not `{"html": ...}`).
  static String bookById(String bookId) {
    return '$siteUrl/hadith/book-card/$bookId';
  }

  /// Build query parameters map from search params
  ///
  /// Converts Dart model query params to URL-compatible format:
  /// - `value` → `skey` for API endpoints
  /// - `value` → `q` for site endpoints
  /// - Converts enums to their query param values
  static Map<String, dynamic> buildQueryParams(
    Map<String, dynamic> params, {
    bool isApiEndpoint = false,
  }) {
    final result = <String, dynamic>{};

    params.forEach((key, value) {
      if (value == null) return;

      // Convert 'value' to 'skey' for API or 'q' for site
      if (key == 'value') {
        result[isApiEndpoint ? 'skey' : 'q'] = value;
      } else {
        result[key] = value;
      }
    });

    return result;
  }

  /// Get single hadith by ID
  static String hadithById(String hadithId) {
    return '$siteUrl/h/$hadithId';
  }

  /// API endpoint for hadith search (returns JSON)
  ///
  /// Query parameters (endpoint capability validation is applied by QuerySerializer):
  /// - `skey`: Search text (API endpoint only)
  /// - `q`: Search text (Site endpoint only)
  /// - `page`: Page number
  /// - `st`: Search method (`w`=all words, `a`=any word, `p`=exact)
  /// - `d[]`: Hadith degree filters (array)
  /// - `t`: Hadith type / zone (`*`, `0`, `1`, `2`, `3`)
  /// - `rawi[]`: Rawi IDs (array)
  /// - `m[]`: Mohdith IDs (array)
  /// - `s[]`: Book IDs (array)
  static String hadithSearchApi(Map<String, dynamic> params) {
    final queryString = _serializeQueryParams(params);
    return '$baseUrl/dorar_api.json?$queryString';
  }

  // ============================================================================
  // Data Endpoints (Static reference data)
  // ============================================================================
  // Note: These endpoints are from the Node.js API wrapper, NOT dorar.net directly.
  // The Dart package uses local assets instead for offline access.

  /// Site endpoint for hadith search (returns HTML)
  ///
  /// Query parameters (endpoint capability validation is applied by QuerySerializer):
  /// - `q`: Search text (Site endpoint only)
  /// - `skey`: Search text (API endpoint only)
  /// - `page`: Page number
  /// - `st`: Search method (`w`/`a`/`p`)
  /// - `d[]`: Hadith degree filters
  /// - `t`: Hadith type / zone (`*`/`0`/`1`/`2`/`3`)
  /// - `rawi[]`: Rawi IDs
  /// - `m[]`: Mohdith IDs
  /// - `s[]`: Book IDs
  /// - `all`: Use Dorar's specialist tab (`#specialist`; returns hadiths with
  ///   takhrij metadata; site UI label: "متخصص")
  static String hadithSearchSite(
    Map<String, dynamic> params, {
    bool specialist = false,
  }) {
    final queryString = _serializeQueryParams(params);
    final specialistParam = specialist ? '&all' : '';
    return '$siteUrl/hadith/search?$queryString$specialistParam';
  }

  /// The editions that hadith page numbers refer to.
  static const String hadithEditions = '$siteUrl/hadith/refs';

  /// The books that explanations are drawn from.
  static const String explanationSources = '$siteUrl/hadith/sharh-refs';

  /// Short biographies of the scholars whose rulings are cited.
  static const String scholarBiographies = '$siteUrl/hadith/tarajem';

  /// Widespread sayings ruled not authentic, 15 to a page.
  static String inauthenticNarrations(int page) =>
      '$siteUrl/fake-hadith?page=$page';

  /// One of the [inauthenticNarrations], by its own numeric ID.
  static String inauthenticNarration(String id) =>
      '$siteUrl/fake-hadith/${Validators.validateNumericId(id, field: 'narrationId')}';

  /// The text Dorar puts on the clipboard for a hadith.
  static String hadithCopyText(String hadithId) =>
      '$siteUrl/h/$hadithId?copy=1';

  /// Get mohdith (scholar) information by ID
  ///
  /// Returns HTML page with scholar information
  static String mohdithById(String mohdithId) {
    return '$siteUrl/hadith/mhd/$mohdithId';
  }

  /// Get sharh (explanation) by ID
  static String sharhById(String sharhId) {
    return '$siteUrl/hadith/sharh/$sharhId';
  }

  /// Search for sharh by hadith text
  ///
  /// This searches for hadiths and returns their sharh if available
  static String sharhByText(String text, {bool specialist = false}) {
    final encodedText = Uri.encodeComponent(text);
    final specialistParam = specialist ? '&all' : '';
    return '$siteUrl/hadith/search?q=$encodedText$specialistParam';
  }

  /// Search for all sharh (similar to hadith search but focused on sharh)
  static String sharhSearch(
    Map<String, dynamic> params, {
    bool specialist = false,
  }) {
    return hadithSearchSite(params, specialist: specialist);
  }

  /// Get similar hadiths by ID
  static String similarHadith(String hadithId) {
    return '$siteUrl/h/$hadithId?sims=1';
  }

  // ============================================================================
  // Helper Methods
  // ============================================================================

  /// Get usul (source chains) hadith by ID
  static String usulHadith(String hadithId) {
    return '$siteUrl/h/$hadithId?osoul=1';
  }

  /// Serialize query parameters to URL query string
  ///
  /// Handles arrays by appending `[]` to the key name:
  /// - `{'rawi': [1, 2]}` becomes `rawi[]=1&rawi[]=2`
  /// - `{'page': 1, 'q': 'test'}` becomes `page=1&q=test`
  ///
  /// This matches the Node.js implementation in `serializeQueryParams.js`
  static String _serializeQueryParams(Map<String, dynamic> params) =>
      QuerySerializer.toQueryString(params);
}
