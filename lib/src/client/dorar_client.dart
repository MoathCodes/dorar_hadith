import '../models/result_details.dart';
import '../database/cache_database.dart';
import '../http/http_client.dart';
import '../http/cached_transport.dart';
import '../models/api_response.dart';
import '../models/book_item.dart';
import '../models/hadith.dart';
import '../models/mohdith_item.dart';
import '../models/rawi_item.dart';
import '../models/search_params.dart';
import '../models/sharh.dart';
import '../models/usul_hadith.dart';
import '../services/book_reference_service.dart';
import '../services/book_service.dart';
import '../services/category_service.dart';
import '../services/reference_discovery_service.dart';
import '../models/related_content.dart';
import '../services/cache_service.dart';
import '../services/hadith_service.dart';
import '../services/inauthentic_narration_service.dart';
import '../services/source_catalogue_service.dart';
import '../services/mohdith_reference_service.dart';
import '../services/mohdith_service.dart';
import '../services/rawi_reference_service.dart';
import '../services/sharh_service.dart';

/// Main client for interacting with the Dorar Hadith API.
///
/// Primary entry point providing access to all services.
///
/// ## Flutter
///
/// Offline reference APIs ([bookRef], [mohdithRef], [rawiRef]) need
/// [`dorar_hadith_flutter`](https://pub.dev/packages/dorar_hadith_flutter).
/// Call `DorarHadithFlutter.ensureInitialized()` in `main()` — do not wire
/// `rootBundle` or [AssetLoader.configure] manually.
///
/// ## Errors
///
/// Online methods throw [DorarException] subclasses on failure. Offline
/// reference lookups return empty lists or `null` when nothing matches; they
/// throw [AssetLoaderException] or a generic [Exception] when bundled assets or
/// `rawi.db` cannot be opened. See the package README for the full matrix.
///
/// ## Services
///
/// ### API Services (from dorar.net)
/// - [hadith] - Search and retrieve hadiths
/// - [sharh] - Get hadith explanations
/// - [mohdith] - Get scholar information
/// - [book] - Get book information
///
/// ### Reference Services (offline)
/// - [mohdithRef] - Browse scholars
/// - [bookRef] - Browse books
/// - [rawiRef] - Browse narrators
///
/// * Using these refrences you can call methods from the API services *
/// * that need IDs to get more details from dorar.net *
///
/// Example:
/// ```dart
/// final client = DorarClient();
///
/// // Search hadiths
/// final results = await client.searchHadith(
///   HadithSearchParams(value: 'الصلاة', page: 1),
/// );
///
/// // Search with filters
/// final filtered = await client.searchHadithDetailed(
///   HadithSearchParams(
///     value: 'النية',
///     specialist: true,
///     degrees: [HadithDegree.authenticHadith],
///   ),
/// );
///
/// // Browse books offline
/// final books = await client.searchBooks('صحيح');
///
/// // Get detailed book info
/// final bookInfo = await client.book.getById(books.first.id);
///
/// // Clean up
/// await client.dispose();
/// ```
class DorarClient {
  /// The HTTP client instance used for all requests.
  final DorarHttpClient _httpClient;

  /// The cache service instance shared across all services.
  final CacheService _cacheService;

  /// Service for hadith-related operations.
  late final HadithService hadith;

  /// Service for sharh (explanation) operations.
  late final SharhService sharh;

  /// Service for mohdith (scholar) operations.
  late final MohdithService mohdith;

  /// Service for book operations.
  late final BookService book;

  late final CategoryService categories;

  /// Widespread sayings that Dorar ruled are not authentic.
  late final InauthenticNarrationService inauthentic;

  /// The editions, explanation sources and scholars Dorar relies on.
  late final SourceCatalogueService catalogue;
  late final ReferenceDiscoveryService referenceDiscovery;

  // === Reference Services (Asset-based, lightweight references) ===

  /// Service for browsing and searching scholars (mohdith) references.
  ///
  /// Browse the dated current scholar selection snapshot.
  /// For detailed information, use [mohdith] service.
  late final MohdithReferenceService mohdithRef;

  /// Service for browsing and searching book references.
  ///
  /// Browse the dated current book selection snapshot.
  /// For detailed information, use [book] service.
  late final BookReferenceService bookRef;

  /// Service for browsing and searching narrator (rawi) references.
  ///
  /// Browse observed narrator choices from the bundled SQLite snapshot.
  late final RawiReferenceService rawiRef;

  /// Creates a new Dorar client.
  ///
  /// [timeout] - Request timeout (default: 15 seconds). Throws
  /// [DorarValidationException] when not positive or longer than 5 minutes.
  ///
  /// Example:
  /// ```dart
  /// final client = DorarClient();
  ///
  /// // Custom configuration
  /// final client = DorarClient(
  ///   timeout: Duration(seconds: 30),
  /// );
  /// ```
  DorarClient({
    Duration timeout = const Duration(seconds: 15),
    DorarHttpClient? httpClient,
    CacheService? cacheService,
  }) : _httpClient = httpClient ?? DorarHttpClient(timeout: timeout),
       _cacheService = cacheService ?? CacheService(database: CacheDatabase()) {
    final transport = CachedDorarTransport(
      client: _httpClient,
      cache: _cacheService,
    );
    // Initialize API services
    hadith = HadithService(
      client: _httpClient,
      cache: _cacheService,
      transport: transport,
    );
    sharh = SharhService(
      client: _httpClient,
      cache: _cacheService,
      transport: transport,
    );
    mohdith = MohdithService(
      client: _httpClient,
      cache: _cacheService,
      transport: transport,
    );
    book = BookService(
      client: _httpClient,
      cache: _cacheService,
      transport: transport,
    );
    categories = CategoryService(
      client: _httpClient,
      cache: _cacheService,
      transport: transport,
    );
    inauthentic = InauthenticNarrationService(transport: transport);
    catalogue = SourceCatalogueService(transport: transport);
    referenceDiscovery = ReferenceDiscoveryService(
      client: _httpClient,
      cache: _cacheService,
      transport: transport,
    );

    // Initialize reference services (asset-based)
    mohdithRef = MohdithReferenceService();
    bookRef = BookReferenceService();
    rawiRef = RawiReferenceService();
  }

  Future<ApiResponse<List<SharhSnippet>>> searchSharhText(
    SharhTextSearchParams params,
  ) => sharh.searchText(params);
  Future<ApiResponse<RelatedHadithResult>> getAlternates(
    String id, {
    bool removeHtml = true,
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) => hadith.getAlternates(
    id,
    removeHtml: removeHtml,
    parsePolicy: parsePolicy,
  );
  Future<ApiResponse<AsbabResult>> getAsbab(
    String id, {
    bool removeHtml = true,
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) => hadith.getAsbab(id, removeHtml: removeHtml, parsePolicy: parsePolicy);

  /// Clear all cached data.
  ///
  /// Forces fresh data retrieval on next request.
  Future<void> clearCache() => _cacheService.clear();

  /// Dispose of resources.
  ///
  /// Closes the HTTP client, cache database, narrator database opened by
  /// [rawiRef], and clears offline [bookRef]/[mohdithRef] maps (closing any
  /// [ClosableAssetLoader], e.g. web [http.Client]). Call once when finished;
  /// do not use the client afterward.
  ///
  /// Does not throw under normal use. Prefer [use] in scripts so disposal runs
  /// even when your callback throws.
  ///
  /// Example:
  /// ```dart
  /// final client = DorarClient();
  /// try {
  ///   // Use client
  /// } finally {
  ///   await client.dispose();
  /// }
  /// ```
  Future<void> dispose() async {
    _httpClient.dispose();
    await _cacheService.dispose();
    await rawiRef.dispose();
    bookRef.dispose();
    mohdithRef.dispose();
  }

  /// Get a specific hadith by its ID.
  ///
  /// This is a convenience method that delegates to [HadithService.getById].
  ///
  /// [hadithId] - The unique identifier of the hadith.
  ///
  /// Returns a [DetailedHadith] object with complete metadata.
  ///
  /// Example:
  /// ```dart
  /// final hadith = await client.getHadithById('12345');
  /// print(hadith.hadith);
  /// ```
  Future<DetailedHadith> getHadithById(String hadithId) =>
      hadith.getById(hadithId);

  /// Get similar hadiths by hadith ID.
  ///
  /// This is a convenience method that delegates to [HadithService.getSimilar].
  ///
  /// [hadithId] - The hadith ID to find similar hadiths for.
  ///
  /// Returns a list of [DetailedHadith] objects.
  ///
  /// Example:
  /// ```dart
  /// final similar = await client.getSimilarHadith('12345');
  /// for (var h in similar) {
  ///   print(h.hadith);
  /// }
  /// ```
  Future<List<DetailedHadith>> getSimilarHadith(String hadithId) =>
      hadith.getSimilar(hadithId);

  /// Get the alternate sahih version of a hadith.
  ///
  /// This is a convenience method that delegates to [HadithService.getAlternate].
  ///
  /// [hadithId] - The hadith ID to find an alternate for.
  ///
  /// Returns a [DetailedHadith] or null if none exists.
  ///
  /// Example:
  /// ```dart
  /// final alt = await client.getAlternateHadith('12345');
  /// if (alt != null) print(alt.hadith);
  /// ```
  Future<DetailedHadith?> getAlternateHadith(String hadithId) =>
      hadith.getAlternate(hadithId);

  /// Get usul (source chains) for a hadith.
  ///
  /// This is a convenience method that delegates to [HadithService.getUsul].
  ///
  /// [hadithId] - The hadith ID to find sources for.
  ///
  /// Returns an [ApiResponse] wrapping [UsulHadith] with the main hadith
  /// and all its source chains.
  ///
  /// Example:
  /// ```dart
  /// final result = await client.getUsulHadith('12345');
  /// print('Sources: ${result.data.count}');
  /// ```
  Future<ApiResponse<UsulHadith>> getUsulHadith(String hadithId) =>
      hadith.getUsul(hadithId);

  /// Get a specific sharh by its ID.
  ///
  /// This is a convenience method that delegates to [SharhService.getById].
  ///
  /// [sharhId] - The unique identifier of the sharh.
  ///
  /// Returns a [Sharh] object.
  ///
  /// Example:
  /// ```dart
  /// final sharh = await client.getSharhById('789');
  /// print(sharh.text);
  /// ```
  Future<Sharh> getSharhById(String sharhId) => sharh.getById(sharhId);

  /// Get a sharh by searching for hadith text.
  ///
  /// This is a convenience method that delegates to [SharhService.getByText].
  ///
  /// [text] - The hadith text to search for.
  /// [specialist] - When `true`, limit results to hadiths that include takhrij
  /// in their metadata (default: false).
  ///
  /// Returns a [Sharh] object with the first matching sharh.
  ///
  /// Example:
  /// ```dart
  /// final sharh = await client.getSharhByText('إنما الأعمال بالنيات');
  /// print(sharh.sharhText);
  /// ```
  Future<Sharh> getSharhByText(String text, {bool specialist = false}) =>
      sharh.getByText(text, specialist: specialist);

  /// Search for all sharh matching a query.
  ///
  /// This is a convenience method that delegates to [SharhService.search].
  ///
  /// [params] - Search parameters (text, page, specialist tab, etc.)
  ///
  /// Returns an [ApiResponse] containing a list of [Sharh] objects.
  ///
  /// Example:
  /// ```dart
  /// final results = await client.searchSharh(
  ///   HadithSearchParams(value: 'الصلاة'),
  /// );
  /// ```
  Future<ApiResponse<List<Sharh>>> searchSharh(HadithSearchParams params) =>
      sharh.search(params);

  /// Search for books by name (lightweight, offline).
  ///
  /// This is a convenience method that delegates to [BookReferenceService.searchBook].
  /// Use this for browsing and selecting books. For detailed information,
  /// use [book.getById()] with the book's ID.
  ///
  /// [query] - The search query text (Arabic).
  /// [limit] - Maximum number of results (default: 20).
  /// [offset] - Number of results to skip (default: 0).
  ///
  /// Returns a list of [BookItem] objects.
  ///
  /// Example:
  /// ```dart
  /// final books = await client.searchBooks('صحيح');
  /// final firstBook = books.first;
  /// final details = await client.book.getById(firstBook.id);
  /// ```
  Future<List<BookItem>> searchBooks(
    String query, {
    int limit = 20,
    int offset = 0,
  }) => bookRef.searchBook(query, limit: limit, offset: offset);

  /// Search for hadiths using the API endpoint (fast, ~15 results).
  ///
  /// This is a convenience method that delegates to [HadithService.searchViaApi].
  ///
  /// [params] - Search parameters including query text, page, filters, etc.
  ///
  /// Returns an [ApiResponse] containing a list of [Hadith] objects
  /// populated with the fields exposed by the Dorar API. Metadata that is only
  /// available via the site scraper (IDs, sharh links, etc.) remains null. Use
  /// [searchHadithDetailed] when you need those extra fields.
  ///
  /// Example:
  /// ```dart
  /// final results = await client.searchHadith(
  ///   HadithSearchParams(value: 'الصلاة', page: 1),
  /// );
  /// print('Found ${results.data.length} hadiths');
  /// ```
  Future<ApiResponse<List<Hadith>>> searchHadith(HadithSearchParams params) =>
      hadith.searchViaApi(params);

  /// Search for hadiths using the site endpoint (detailed, ~30 results with full metadata).
  ///
  /// This is a convenience method that delegates to [HadithService.searchViaSite].
  ///
  /// [params] - Search parameters including query text, page, specialist tab,
  /// filters, etc.
  ///
  /// Returns an [ApiResponse] containing a list of [DetailedHadith] objects with complete metadata.
  ///
  /// Example:
  /// ```dart
  /// final results = await client.searchHadithDetailed(
  ///   HadithSearchParams(
  ///     value: 'النية',
  ///     specialist: true,
  ///     degrees: [HadithDegree.authenticHadith],
  ///   ),
  /// );
  /// for (var hadith in results.data) {
  ///   print('${hadith.hadith} - ${hadith.grade}');
  /// }
  /// ```
  Future<ApiResponse<List<DetailedHadith>>> searchHadithDetailed(
    HadithSearchParams params,
  ) => hadith.searchViaSite(params);

  // === Reference Service Convenience Methods ===

  /// Search for scholars by name.
  ///
  /// This is a convenience method that delegates to [MohdithReferenceService.searchMohdith].
  /// Use this for browsing and selecting scholars. For detailed information,
  /// use [mohdith.getById()] with the scholar's ID.
  ///
  /// [query] - The search query text (Arabic).
  /// [limit] - Maximum number of results (default: 20).
  /// [offset] - Number of results to skip (default: 0).
  ///
  /// Returns a list of [MohdithItem] objects.
  ///
  /// Example:
  /// ```dart
  /// final scholars = await client.searchMohdith('البخاري');
  /// final firstScholar = scholars.first;
  /// final details = await client.mohdith.getById(firstScholar.id);
  /// ```
  Future<List<MohdithItem>> searchMohdith(
    String query, {
    int limit = 20,
    int offset = 0,
  }) => mohdithRef.searchMohdith(query, limit: limit, offset: offset);

  /// Search for narrators by name (lightweight, database-backed).
  ///
  /// This is a convenience method that delegates to [RawiReferenceService.searchRawi].
  /// Use this for browsing and selecting narrators from the bundled narrator-choice database.
  ///
  /// [query] - The search query text (Arabic, normalized automatically).
  /// [limit] - Maximum number of results (default: 20).
  /// [offset] - Number of results to skip (default: 0).
  ///
  /// Returns a list of [RawiItem] objects.
  ///
  /// Example:
  /// ```dart
  /// final narrators = await client.searchRawi('أبو هريرة', limit: 10);
  /// for (var narrator in narrators) {
  ///   print('${narrator.name} (ID: ${narrator.id})');
  /// }
  /// ```
  Future<List<RawiItem>> searchRawi(
    String query, {
    int limit = 20,
    int offset = 0,
  }) => rawiRef.searchRawi(query, limit: limit, offset: offset);

  Future<ApiResponse<RelatedHadithResult>> getSimilarResult(
    String id, {
    bool removeHtml = true,
    ParsePolicy parsePolicy = ParsePolicy.strict,
  }) => hadith.getSimilarResult(
    id,
    removeHtml: removeHtml,
    parsePolicy: parsePolicy,
  );

  /// Use the client safely with automatic disposal.
  ///
  /// Creates a temporary [DorarClient], passes it to [fn], and ensures
  /// [dispose] is called in a finally block. Exceptions from [fn] propagate
  /// after disposal completes.
  ///
  /// Example:
  /// ```dart
  /// final data = await DorarClient.use((c) async {
  ///   final res = await c.searchHadith(HadithSearchParams(value: 'الصلاة'));
  ///   return res.data;
  /// });
  /// ```
  static Future<T> use<T>(
    Future<T> Function(DorarClient c) fn, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final client = DorarClient(timeout: timeout);
    try {
      return await fn(client);
    } finally {
      await client.dispose();
    }
  }
}
