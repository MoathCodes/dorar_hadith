import 'dart:convert';

import '../models/book_item.dart';
import '../utils/arabic_search.dart';
import '../utils/asset_loader/asset_loader.dart';

/// Service for browsing and searching Hadith books.
///
/// Loads book data from JSON asset file.
/// For detailed book information, use `BookService`.
class BookReferenceService {
  /// Asset loader for reading JSON files.
  final AssetLoader _assetLoader;

  /// Path to the book.json file.
  final String _assetPath;

  /// In-memory cache of all books (key = ID).
  Map<String, BookItem>? _cache;

  /// Create a new service instance.
  ///
  /// [assetLoader] defaults to the platform-specific loader if not provided.
  /// [_assetPath] defaults to 'assets/data/book.json'.
  BookReferenceService({
    AssetLoader? assetLoader,
    this._assetPath = 'assets/data/book.json',
  }) : _assetLoader = assetLoader ?? createAssetLoader();

  /// Count books. If [query] provided, counts only matching books.
  Future<int> countBooks({String? query}) async {
    await initialize();

    if (query == null || query.isEmpty) {
      return _cache!.values
          .where((item) => item.currentSelectable)
          .where((item) => item.currentSelectable)
          .length;
    }

    return _cache!.values
        .where((item) => item.currentSelectable)
        .where(
          (book) =>
              (fuzzyMatch(book.name, query) ||
              book.historicalNames.any((name) => fuzzyMatch(name, query))),
        )
        .length;
  }

  /// Get all books with pagination support.
  ///
  /// - [limit]: Maximum results to return (default: 20)
  /// - [offset]: Number of results to skip (default: 0)
  Future<List<BookItem>> getAllBooks({int limit = 20, int offset = 0}) async {
    await initialize();

    return _cache!.values
        .where((item) => item.currentSelectable)
        .skip(offset)
        .take(limit)
        .toList();
  }

  /// Get a book by ID. Returns null if not found.
  Future<BookItem?> getBookById(String id) async {
    await initialize();
    return _cache![id];
  }

  /// Get books by a list of IDs. Skips invalid IDs.
  Future<List<BookItem>> getBooksByIds(List<String> ids) async {
    await initialize();

    final results = <BookItem>[];
    for (final id in ids) {
      final book = _cache![id];
      if (book != null) {
        results.add(book);
      }
    }
    return results;
  }

  /// Load book data from JSON and build the in-memory cache.
  /// Safe to call multiple times (subsequent calls do nothing).
  Future<void> initialize() async {
    // Skip if already initialized
    if (_cache != null) return;

    // Load JSON content
    final jsonString = await _assetLoader.loadString(_assetPath);
    final List<dynamic> jsonList = json.decode(jsonString) as List<dynamic>;

    // Parse and build cache
    final loaded = <String, BookItem>{};
    for (final item in jsonList) {
      final book = BookItem.fromJson(item as Map<String, dynamic>);
      loaded[book.id] = book;
    }
    _cache = loaded;
  }

  /// Search books by name using fuzzy Arabic matching.
  ///
  /// The [query] is normalized before matching (diacritics removed).
  /// Returns paginated results.
  Future<List<BookItem>> searchBook(
    String query, {
    int limit = 20,
    int offset = 0,
  }) async {
    await initialize();

    if (query.isEmpty) {
      return getAllBooks(limit: limit, offset: offset);
    }

    // Filter using fuzzy matching
    final matches = _cache!.values
        .where((item) => item.currentSelectable)
        .where(
          (book) =>
              (fuzzyMatch(book.name, query) ||
              book.historicalNames.any((name) => fuzzyMatch(name, query))),
        )
        .skip(offset)
        .take(limit)
        .toList();

    return matches;
  }

  /// Clears the in-memory book map and closes a [ClosableAssetLoader] if used.
  void dispose() {
    _cache = null;
    final loader = _assetLoader;
    if (loader is ClosableAssetLoader) {
      loader.close();
    }
  }
}
