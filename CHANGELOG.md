# Changelog

## Contents

- [0.8.0 (2026-12-27)](#080-2026-12-27)
- [0.7.0 (2026-10-08)](#070-2026-10-08)
- [0.6.1 (2026-10-06)](#061-2026-10-06)
- [0.6.0 (2026-10-06)](#060-2026-10-06)
- [0.5.0](#050)
- [0.4.0](#040)
- [0.3.1](#031)
- [0.3.0](#030)
- [0.2.0](#020)
- [0.1.1 - 2025-11-11](#011---2025-11-11)
- [0.1.0 - 2025-11-10](#010---2025-11-10)

## 0.8.0 (2026-12-27)

Read the [migration guide](doc/MIGRATION_0_8_0.md). An exhaustive `switch` over `DorarException` needs one new case.

### New on the site

- `client.inauthentic` reads «أحاديث منتشرة لا تصح»: widespread sayings with Dorar's ruling on each, and the authentic hadith it offers instead.
- `client.catalogue` reads the printed editions, the explanation sources and the scholars' biographies that Dorar relies on.
- `CategoryBrowseParams` accepts `types`, `degrees` and `sort`, the filters on a topic's page.
- `client.hadith.getCopyText` gives the text of the site's copy button.
- `DorarOfficialApi` covers Dorar's official hadith API, for those it has given a token. It was tested against the documented examples, not with a live token.

### For screens

- `rulings` lists a hadith's rulings, each with its own tone. `hasSourceValue` treats Dorar's `-` as missing.
- `recordKey` is a bookmark key that stays the same on every platform. `matchesRecordKey` also finds the older kind.
- `findArabicMatches` finds words in vocalized text and gives ranges in the original.
- `documentParagraphs` gives an explanation's paragraphs ready to lay out. `RenderToken` has `link` and `glossary`.
- IDs have `tryParse`, and `webUri` where Dorar has a public page. Records have `webUri`, `explanationId`, `offersUsul` and `hasSameContentAs`.
- `DetailedHadith.recoverFromJson` reads the plain fields of a damaged saved record.
- Smaller helpers: `ExplanationReference.label`, `HadithCategory.toThematicCategory`, `ReferenceChoice.fromItem`, `HadithSearchParams.hasQuery` and `Validators.maxOptionalPhrases`.

### Changed

- **Breaking:** 401 and 403 throw `DorarAccessDeniedException` instead of `DorarNetworkException`.
- `recordId`, `sourceId` and `gradingScholarId` return null for an ID Dorar could not have issued. They used to throw.
- `HadithRecordId` accepts `-` and `_`.
- `getChildren` gives `https://dorar.net` addresses instead of `https://www.dorar.net`.

### Fixed

- Hadiths in a topic no longer start with the dash of the list. Records saved with it lose it when read.
- `SharhSnippet.text` no longer keeps the result number and the blank lines around the excerpt. `document` still has them.
- Links to a record's sources are recognized in both forms the site uses.
- A full cache no longer loads every saved response to remove the oldest one.
- A cache that cannot be read or cleaned no longer blocks requests.
- A cache entry expires at its expiry time, not just after it. On Windows an entry with no lifetime could still be returned.

## 0.7.0 (2026-10-08)

- Add `VerdictTone.positive`, `negative` and `unmarked` from observed source judgment highlights, with no inference from wording or search filters.
- Expose `verdictTone` on hadiths, Sharh headers and citations, plus `Verdict.tone`. Keep embedded and related judgments independent.
- Preserve tones in JSON and historical-model conversion; missing, null and unknown saved values default to `unmarked`.
- Keep grade strings, search-filter IDs, source documents and cache format unchanged. Add matching English and Arabic usage examples.
- Preserve complete metadata values in category and sibling-label layouts, including split judgments and their source highlights. Reject malformed CSS color values.
- Make cache maintenance errors awaitable, honor explicit memory-cache TTLs, and reject operations after disposal.
- Publish offline reference maps only after complete decoding. Refresh from the shipped snapshot so historical IDs and names survive later captures.
- Accept HTTP-date and numeric `Retry-After` headers while preserving rate-limit errors. Select the browser asset loader for WebAssembly.

## 0.6.1 (2026-10-06)

- Fix README and changelog contents links for pub.dev rendering by using generated heading IDs.
- Keep English and Arabic README content aligned.

## 0.6.0 (2026-10-06)

### Added

- Typed identifiers and dynamic filters, endpoint capabilities, thematic discovery/browse, online scholar/book and narrator choices.
- Complete alternate collections, separately identified similar/context records, and explanation-prose search including AJAX paging.
- Source documents, block/range/link/glossary/Quran/neutral-quotation annotations, safe HTML, custom render tokens, and reviewed-attribution validation.
- Scoped header/embedded citation metadata, provenance/diagnostics/pagination, preserved bibliography dates, and reference manifests/refresh tooling.
- Schema-2 narrator keys with symmetric Arabic search/count and an explicit non-destructive custom-database migration helper.

### Changed

- `Sharh.hadith` now uses `DetailedHadith`; saved historical JSON remains readable.
- Strict parsing reports malformed candidates; best-effort operation is explicit.
- Raw-response cache format 3 prevents result-model and rendering collisions without resetting SQLite.
- Quick API inputs reject unverified marfoo/narrator scopes; site scopes serialize as repeated arrays.
- Native assets resolve from the installed package independently of working directory and open read-only.

Publication checks and platform coverage are recorded in the release guide.

### Changes included from earlier development

### Breaking

- Corrected `BookReference` IDs to match Dorar `book.json`; removed constants
  with no Dorar entry (`musnadAhmad`, `muwattaMalik`, `musnadDarimi`,
  `musannafIbnAbiShaybah`, `musannafAbdRazzaq`). Use `BookReferenceService.searchBook`
  to discover available books.
- Removed unused `BookItem.author` / `mohdithId` / `category` and
  `BookReferenceService.getBooksByCategory` / `getBooksByMohdith` (assets only
  provide `key`/`value`). Use `BookService.getById` for author and edition details.

### Fixed

- Site/detail cleaning removes verified display prefixes while retaining internal
  dashes, HTML attributes, Arabic marks, punctuation and block boundaries.
- Persistent cache keys are scoped with `CacheService.formatVersion` so
  upgrades ignore stale parsed matn instead of serving it until TTL expiry.
- `DorarHttpClient` sends browser-like default headers to reduce Dorar 403s.
- `SharhService.getByText` uses percent-encoded URLs via `DorarEndpoints.sharhByText`.
- `searchViaApi` / `searchViaSite` validate `value` and `page` locally.
- Fixed `RawiReference.anasBinMalik` Arabic label (`أنس بن مالك`).
- Docs and tests synced with nested `Sharh` / `MohdithItem` / book constants.

### Added

- `CacheDatabase.countCacheEntries()` and `evictOldestEntries()` for bounded SQLite cache eviction.
- `CacheService.maxSqliteRows` (default: 750) caps persistent cache rows with LRU eviction by `createdAt`.
- Periodic `clearExpiredCache()` every 50 cache writes.

### Changed

- `CacheService.set()` now enforces the SQLite row cap after each insert.

## 0.5.0

### Breaking

- Removed Flutter setup helpers (`configureFlutterAssetLoader`, `createFlutterConnectionFactory`, `FlutterAssetLoader`) from core exports. Flutter apps must use the new [`dorar_hadith_flutter`](https://pub.dev/packages/dorar_hadith_flutter) package.

### Added

- New companion package [`dorar_hadith_flutter`](https://pub.dev/packages/dorar_hadith_flutter) for Flutter asset and database wiring.
- Declared `flutter: assets:` in pubspec so bundled offline data ships correctly to Flutter consumers.

### Changed

- Default cache TTL increased from 1 day to 7 days (`CacheService`, `InMemoryCacheManager`).
- `sqlite3` dependency updated to `^3.2.0`.
- Bumped the minimum Dart SDK to 3.12.0.

### Fixed

- `AssetLoader.configure()` is no longer overwritten when the platform default loader registers after an explicit Flutter override.

## 0.4.0

### New Features

- **Sharh search**: Added `SharhService.search()` and `DorarClient.searchSharh()` to search for all available sharh (explanations) matching a query, matching the Node.js `getAllSharhUsingSiteDorar` endpoint.
- **Hadith categories**: `DetailedHadith` now includes thematic categories (التصنيف الموضوعي) parsed from Dorar.net search results via a new `HadithCategory` model.
- **Pagination metadata**: `SearchMetadata` now exposes `currentPageCount`, `total`, `totalPages`, `hasNextPage`, and `hasPrevPage` for both API and site search endpoints.
- **Convenience methods**: Added `getSimilarHadith()`, `getAlternateHadith()`, `getUsulHadith()`, `getSharhByText()`, and `searchSharh()` directly on `DorarClient` for quicker access.

### Fixes

- **Query serialization**: `removeHtml` and `specialist` are no longer sent upstream to Dorar.net, matching the Node.js middleware behavior that strips them before forwarding.
- **Grade fallback**: When `grade` is empty but `explainGrade` has a value, the parser now copies `explainGrade` to `grade`, matching the Node.js fallback behavior.
- **JSON serialization**: Fixed `toJson()` on nested Freezed objects (`ApiResponse`, `Sharh`, `DetailedHadith`) to properly call `.toJson()` on child models via `explicit_to_json: true`.

### Documentation

- Updated README (EN/AR) with examples for sharh search, convenience methods, categories, and expanded pagination metadata.

## 0.3.1

- Fixed a bug with the cache system where the removeHtml parameter doesn't effect the cache

## 0.3.0

- **New Feature**: Implemented a persistent caching system using Drift (SQLite).
  - Replaced the in-memory cache with a robust, persistent database (`cache.db`).
  - Supports native platforms (Windows, Linux, macOS, Android, iOS) using `sqlite3`.
  - Supports Web using `sqlite3.wasm` (requires `sqlite3.wasm` and `drift_worker.dart.js` in web root).
- **Improvement**: Enhanced `CacheService` to handle complex objects and metadata efficiently.
- **Internal**: Refactored database connection logic to support multiple databases (`rawi.db` and `cache.db`) seamlessly across platforms.

## 0.2.0

- Added the richer `DetailedHadith`/`ExplainedHadith` layers plus the unified
  `hukm` getter so consumers no longer juggle `grade` vs `explainGrade` when
  printing verdicts.
- Updated `DorarClient`/`HadithService` quick-search APIs to keep returning
  lightweight `Hadith` rows while detailed/site endpoints now surface the full
  `DetailedHadith` payloads.
- Switched `UsulHadith` to wrap the new `DetailedHadith` so similar/alternate
  flags and sharh metadata are always available.
- Introduced `DorarClient.use(...)` for one-off scripts—resources are disposed
  automatically after the provided callback completes.
- Refactored `Sharh` to expose the embedded `ExplainedHadith`, giving direct
  access to takhrij, pass-through helpers, and `Sharh.text` as an alias for the
  commentary body.
- Bumped the minimum Dart SDK to 3.10.0 (and `http` to 1.6.0) to pick up the
  latest language/runtime fixes.
- Moved asset-loader utilities under `src/utils/asset_loader/` with explicit
  registration hooks so each platform can configure its loader cleanly.
- Removed the deprecated `BookReference.popularBooks` helpers to avoid stale
  curated lists.
- Refreshed README (EN/AR) and dartdoc content to explain the new models and
  public API changes.

## 0.1.1 - 2025-11-11

- Small improvements

## 0.1.0 - 2025-11-10

- Initial public release of `dorar_hadith`.
- Hadith search via API and site (quick and detailed).
- Fetch hadith by ID, similar hadiths, alternate sahih, and usul (sources).
- Sharh (explanations) search and fetch by ID.
- Offline reference data services for books, scholars (mohdith), and narrators (rawi).
- Bundled SQLite database for narrators (rawi) with Drift ORM.
- Robust error handling with sealed `DorarException` hierarchy and helper messages.
- Arabic search utilities (fuzzy match, diacritics stripping).
- Extensive unit, integration, and snapshot tests.
- Example app under `example/` covering the main features.
