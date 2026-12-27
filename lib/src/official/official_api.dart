import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/hadith_degree.dart';
import '../constants/search_method.dart';
import '../models/discovery.dart';
import '../models/identifiers.dart';
import '../utils/exceptions.dart';
import '../utils/validators.dart';
import 'official_hadith.dart';

/// Where the official API looks for the words.
enum OfficialSearchIn { hadith, sharh }

/// How much of a matching explanation to return.
enum OfficialSharhText { full, excerpt }

/// A search on the official API. It has no paging.
class OfficialSearchParams {
  const OfficialSearchParams({
    required this.query,
    this.limit,
    this.searchIn = OfficialSearchIn.hadith,
    this.method,
    this.degrees = const [],
    this.sources = const [],
    this.scholars = const [],
    this.highlight = false,
    this.distinct = false,
    this.sharhText = OfficialSharhText.full,
  });

  /// 2 to 200 characters.
  final String query;

  /// 1 to 10. Dorar returns 5 when this is null.
  final int? limit;
  final OfficialSearchIn searchIn;

  /// Dorar matches all the words when this is null.
  final SearchMethod? method;
  final List<HadithDegree> degrees;

  /// Up to 10 books. The ids are the same ones that site search uses.
  final List<BookId> sources;

  /// Up to 10 scholars whose rulings to include.
  final List<ScholarId> scholars;

  /// Puts `<em>` around each match.
  final bool highlight;

  /// One result for each group of narrations of the same hadith.
  final bool distinct;

  /// Only for [OfficialSearchIn.sharh].
  final OfficialSharhText sharhText;
}

/// Dorar's official hadith API, for those it has approved.
///
/// Access needs a token, which Dorar sends after reviewing a request:
/// https://dorar.net/api-services/request. Its terms
/// (https://dorar.net/api-services/terms) shape this class:
///
/// - **The token must stay on a server.** Use the default constructor in server
///   code only. An app calls your server, with [DorarOfficialApi.throughServer].
/// - **Nothing is cached here.** You may cache answers for at most 48 hours.
/// - **60 requests a minute** for each account. Nothing is retried here.
///
/// This class has been tested against the examples in Dorar's documentation,
/// not with a live token.
class DorarOfficialApi {
  /// For servers. The [token] is sent to dorar.net and nowhere else.
  DorarOfficialApi({
    required String token,
    http.Client? client,
    Duration timeout = const Duration(seconds: 15),
  }) : this._(
         Uri.parse('https://dorar.net/api/v1/hadith'),
         {'Authorization': 'Bearer $token'},
         client,
         timeout,
       );

  /// For apps. [baseUrl] is an address on your own server that adds the token
  /// and passes `/search`, `/{id}` and `/filters/{field}` on to Dorar.
  ///
  /// [headers] can carry your app's own sign-in, never Dorar's token.
  DorarOfficialApi.throughServer(
    Uri baseUrl, {
    Map<String, String> headers = const {},
    http.Client? client,
    Duration timeout = const Duration(seconds: 15),
  }) : this._(baseUrl, headers, client, timeout);

  DorarOfficialApi._(
    this._baseUrl,
    this._headers,
    http.Client? client,
    this._timeout,
  ) : _client = client ?? http.Client(),
      _ownsClient = client == null {
    if (!_baseUrl.isScheme('https') &&
        !const {'localhost', '127.0.0.1', '::1'}.contains(_baseUrl.host)) {
      throw ArgumentError.value(_baseUrl, 'baseUrl', 'Must use HTTPS');
    }
    Validators.validateTimeout(_timeout);
  }
  final Uri _baseUrl;
  final Map<String, String> _headers;
  final http.Client _client;
  final bool _ownsClient;
  final Duration _timeout;

  Future<List<OfficialHadith>> search(OfficialSearchParams params) async {
    _length(params.query, 200);
    _range(params.limit, 10);
    if (params.sources.length > 10 || params.scholars.length > 10) {
      throw const DorarValidationException(
        'The official API takes at most 10 books and 10 scholars',
        field: 'filters',
        rule: 'max',
      );
    }
    if (params.distinct && params.searchIn != OfficialSearchIn.hadith) {
      throw const DorarValidationException(
        'distinct works only when searching hadith text',
        field: 'distinct',
      );
    }
    final data = await _get(
      ['search'],
      {
        'q': params.query.trim(),
        'limit': ?params.limit?.toString(),
        'degree': ?_numbers(params.degrees.map((degree) => degree.id)),
        if (params.searchIn == OfficialSearchIn.sharh) ...{
          'in': 'sharh',
          'sharh_text': params.sharhText.name,
        },
        if (params.method != null)
          'match': switch (params.method!) {
            SearchMethod.anyWord => 'any',
            SearchMethod.allWords => 'all',
            SearchMethod.exactMatch => 'phrase',
          },
        if (params.highlight) 'highlight': '1',
        'source': ?_numbers(params.sources.map((id) => id.value)),
        'muhaddith': ?_numbers(params.scholars.map((id) => id.value)),
        if (params.distinct) 'distinct': '1',
      },
    );
    return _parse(
      () => List.unmodifiable(
        (data as List).map(
          (item) => OfficialHadith.fromJson(item as Map<String, dynamic>),
        ),
      ),
    );
  }

  /// One hadith, with only the additions in [include].
  ///
  /// Dorar grants this call, and each addition, separately to an account. What
  /// a hadith does not have is left empty: compare with
  /// [OfficialHadith.includes].
  Future<OfficialHadith> getById(
    String id, {
    Set<OfficialInclude> include = const {},
  }) async {
    final data = await _get(
      [Validators.validateHadithId(id)],
      {
        if (include.isNotEmpty)
          'include': include.map((value) => value.value).join(','),
      },
    );
    return _parse(() => OfficialHadith.fromJson(data as Map<String, dynamic>));
  }

  /// Up to three books whose name contains [query], most cited first.
  Future<List<ReferenceChoice>> searchSources(String query, {int? limit}) =>
      _filter('source', query, limit);

  /// Up to three scholars whose name contains [query], most cited first.
  Future<List<ReferenceChoice>> searchScholars(String query, {int? limit}) =>
      _filter('muhaddith', query, limit);

  /// Closes the connection, unless you supplied the client.
  void dispose() {
    if (_ownsClient) _client.close();
  }

  Future<List<ReferenceChoice>> _filter(
    String field,
    String query,
    int? limit,
  ) async {
    _length(query, 60);
    _range(limit, 3);
    final data = await _get(
      ['filters', field],
      {'q': query.trim(), if (limit != null) 'limit': '$limit'},
    );
    return _parse(
      () => List.unmodifiable(
        (data as List).map(
          (item) => ReferenceChoice(
            id: '${(item as Map)['id']}',
            name: item['name'] as String,
          ),
        ),
      ),
    );
  }

  Future<Object?> _get(List<String> path, Map<String, String> query) async {
    final url = _baseUrl.replace(
      pathSegments: [
        ..._baseUrl.pathSegments.where((segment) => segment.isNotEmpty),
        ...path,
      ],
      queryParameters: query.isEmpty ? null : query,
    );
    // A redirect could carry the token to another address.
    final request = http.Request('GET', url)
      ..followRedirects = false
      ..headers.addAll({'Accept': 'application/json', ..._headers});
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_timeout);
    } on TimeoutException {
      throw DorarTimeoutException(
        'Request timed out after ${_timeout.inSeconds} seconds',
        timeout: _timeout,
      );
    } on http.ClientException catch (error) {
      throw DorarNetworkException('Network error: ${error.message}');
    } on Exception catch (error) {
      // A failed secure connection is not a ClientException.
      throw DorarNetworkException('Unexpected error: $error');
    }
    final bytes = response.bodyBytes;
    if (response.statusCode != 200) {
      final body = utf8.decode(bytes, allowMalformed: true);
      throw _failure(response, body, path);
    }
    // Damaged text is an error: it must not reach a reader as a hadith.
    return _parse(
      () => (jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>)['data'],
    );
  }

  static DorarException _failure(
    http.Response response,
    String body,
    List<String> path,
  ) {
    final status = response.statusCode;
    // The documentation lists these codes but not the shape of an error body.
    final code = const [
      'token_missing',
      'token_invalid',
      'client_disabled',
      'encyclopedia_not_allowed',
      'include_not_allowed',
      'invalid_request',
      'not_found',
      'rate_limit_exceeded',
      'search_unavailable',
      'service_unavailable',
    ].where(body.contains).firstOrNull;
    final details = {'code': ?code};
    return switch (status) {
      401 || 403 => DorarAccessDeniedException(
        code ?? 'The official API refused the request',
        statusCode: status,
        details: details,
      ),
      404 => DorarNotFoundException(
        code ?? 'Not found',
        resource: path.join('/'),
        details: details,
      ),
      422 => DorarValidationException(
        code ?? 'The official API rejected a parameter',
        details: details,
      ),
      429 => DorarRateLimitException(
        code ?? 'Too many requests',
        resetAt: _resetAt(response.headers['retry-after']),
        limit: 60,
        details: details,
      ),
      _ => DorarServerException(
        code ?? 'Unexpected answer from the official API',
        statusCode: status,
        details: details,
      ),
    };
  }

  static DateTime? _resetAt(String? retryAfter) {
    final seconds = int.tryParse(retryAfter ?? '');
    return seconds == null || seconds < 0
        ? null
        : DateTime.now().toUtc().add(Duration(seconds: seconds));
  }

  static T _parse<T>(T Function() read) {
    try {
      return read();
    } on FormatException catch (error) {
      throw DorarParseException('Invalid official API answer', cause: error);
    } on TypeError catch (error) {
      throw DorarParseException('Invalid official API answer', cause: error);
    }
  }

  /// Dorar's comma-separated form. Id 0 means "all" on the site, so it is
  /// dropped, and with nothing left there is no filter.
  static String? _numbers(Iterable<String> ids) {
    final list = ids.where((id) => id != '0').toSet().toList()..sort();
    return list.isEmpty ? null : list.join(',');
  }

  static void _length(String query, int max) {
    final length = query.trim().length;
    if (length >= 2 && length <= max) return;
    throw DorarValidationException(
      'The official API needs 2 to $max characters',
      field: 'query',
      rule: length < 2 ? 'min' : 'max',
    );
  }

  static void _range(int? limit, int max) {
    if (limit == null || limit >= 1 && limit <= max) return;
    throw DorarValidationException(
      'limit must be from 1 to $max',
      field: 'limit',
      rule: 'range',
    );
  }
}
