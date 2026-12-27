# Changelog

## Contents

- [0.8.0 (2026-12-27)](#080-2026-12-27)
- [0.7.0 (2026-10-08)](#070-2026-10-08)
- [0.6.1 (2026-10-06)](#061-2026-10-06)
- [0.6.0 (2026-10-06)](#060-2026-10-06)
- [0.5.0](#050)

## 0.8.0 (2026-12-27)

- Depend on core `^0.8.0`. Its [migration guide](https://github.com/MoathCodes/dorar_hadith/blob/main/doc/MIGRATION_0_8_0.md) lists what can break.
- A damaged cache no longer blocks requests. The adapter leaves the file in place, uses `dorar_hadith_1_cache.db` beside it, and opens the cache outside the UI isolate.
- Replace a damaged copy of the managed narrator snapshot instead of failing until the user deletes the file.

## 0.7.0 (2026-10-08)

- Depend on core `^0.7.0`, including the three-value verdict tone API.
- Add matching English and Arabic card-color examples with explicit core imports. Tone parsing remains in the core package.

## 0.6.1 (2026-10-06)

- Fix README and changelog contents links for pub.dev rendering by using generated heading IDs.
- Keep English and Arabic README content aligned.

## 0.6.0 (2026-10-06)

- Verify transitive reference manifest/asset hashes and install immutable schema-2 snapshots atomically under versioned filenames.
- Preserve old references, mutable API cache, custom ownership, and unrelated files during upgrades.
- Share concurrent initialization, retry failures, reject conflicting configuration, and publish factories only after successful validation.
- Preserve ByteData slice offsets/lengths and expose typed actionable adapter errors.
- Isolate native SQLite imports from browser builds; browser setup uses the core snapshot-specific WebAssembly connection.
- Use the hosted core dependency `^0.6.0` and include an independent native/web example; exclude development overrides from package manifests.

Publication checks and platform coverage are tracked in the core release record.

### Changes included from earlier development

### Added

- `createFlutterCacheConnectionFactory`: opens `cache.db` in a writable app directory.
- `ensureInitialized()` now wires `CacheDatabase.configureConnection` alongside `rawi.db`, so API response caching uses the application support directory instead of the process working directory.

## 0.5.0

- Initial release: `DorarHadithFlutter.ensureInitialized()` wires asset loading and `rawi.db` for Flutter apps.
- Re-exports advanced hooks (`configureFlutterAssetLoader`, `createFlutterConnectionFactory`).
- Bumped the minimum Dart SDK to 3.12.0 and Flutter SDK to 3.44.0.
