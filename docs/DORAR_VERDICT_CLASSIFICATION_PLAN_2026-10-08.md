# Dorar verdict tone: research and implementation plan

Research date: 8 October 2026, Asia/Riyadh. Baseline: `dorar_hadith` and `dorar_hadith_flutter` 0.6.1, SDK commit `ed470db6c62a38a701ecb4100a7fa39a6cb2fb13`.

Status: implemented and published as 0.7.0 for both packages on 8 October 2026. Scope is one enum and tone accessors.

Expose the site's judgment highlight as `VerdictTone.positive`, `VerdictTone.negative`, or `VerdictTone.unmarked`. Unknown and unavailable presentation also return `unmarked`. Apps can use the tone to format cards while displaying the existing source judgment text.

## Contents

- [What the live site exposes](#what-the-live-site-exposes)
- [Evidence and sample size](#evidence-and-sample-size)
- [Public API](#public-api)
- [Tone extraction](#tone-extraction)
- [Parser and endpoint integration](#parser-and-endpoint-integration)
- [Compatibility and saved data](#compatibility-and-saved-data)
- [Implementation sequence](#implementation-sequence)
- [Tests and acceptance criteria](#tests-and-acceptance-criteria)
- [Documentation and release](#documentation-and-release)
- [Tawaq adoption](#tawaq-adoption)
- [Audit fixes](#audit-fixes)
- [Implementation verification](#implementation-verification)

## What the live site exposes

The following are independently fetched record pages. Their judgment labels use two highlighted groups, with some judgments left unmarked. صحيح and حسن share green; ضعيف and موضوع share pink.

| Source wording | Direct examples | Observed background | Verdict tone |
| --- | --- | --- | --- |
| صحيح | [wcyAMgeR](https://dorar.net/h/wcyAMgeR), [uWgwA59f](https://dorar.net/h/uWgwA59f), [elN2gQSI](https://dorar.net/h/elN2gQSI) | `#e8f5e9` | `positive` |
| حسن | [ixj5fNp2](https://dorar.net/h/ixj5fNp2), [aVECIvkP](https://dorar.net/h/aVECIvkP) | `#e8f5e9` | `positive` |
| حسن | [elg2UdGz](https://dorar.net/h/elg2UdGz), [CR2Lyt38](https://dorar.net/h/CR2Lyt38), [91TBCtNE](https://dorar.net/h/91TBCtNE) | No judgment background | `unmarked` |
| ضعيف | [6y6pYWK6](https://dorar.net/h/6y6pYWK6), [BRpyQaPP](https://dorar.net/h/BRpyQaPP) | `#FFB6C1` | `negative` |
| موضوع | [DOyuhuRn](https://dorar.net/h/DOyuhuRn), [ZNIjDKCT](https://dorar.net/h/ZNIjDKCT), [O7sx39P0](https://dorar.net/h/O7sx39P0), [Q0jZhzCM](https://dorar.net/h/Q0jZhzCM) | `#FFB6C1` | `negative` |
| حسن صحيح | [JgqV3mbL](https://dorar.net/h/JgqV3mbL), [2nsK8kfB](https://dorar.net/h/2nsK8kfB) | Green | `positive` |
| إسناده صحيح على شرط مسلم | [uZlt2txC](https://dorar.net/h/uZlt2txC) | Green | `positive` |
| إسناده ضعيف | [x0ALY9bj](https://dorar.net/h/x0ALY9bj), [umte6HDj](https://dorar.net/h/umte6HDj) | Pink | `negative` |
| ضعيف جداً | [j0j8uiR3](https://dorar.net/h/j0j8uiR3) | Pink | `negative` |
| حسن لغيره | [sCeWI8Yj](https://dorar.net/h/sCeWI8Yj) | Green | `positive` |
| صحيح لغيره | [7PS5RHwH](https://dorar.net/h/7PS5RHwH) | Green | `positive` |
| ثابت | [ROZIcbYR](https://dorar.net/h/ROZIcbYR) | Green | `positive` |
| [فيه] سليمان النخعي كذاب | [TIOJKxvm](https://dorar.net/h/TIOJKxvm) | Pink | `negative` |

Saved screenshots: [صحيح](research/verdict-ui-2026-10-08/sahih.png), [حسن](research/verdict-ui-2026-10-08/hasan.png), [ضعيف](research/verdict-ui-2026-10-08/daif.png), [موضوع](research/verdict-ui-2026-10-08/fabricated.png).

Highlighted detail pages use markup such as:

```html
<strong class="px-2" style="background-color: #e8f5e9;">
  خلاصة حكم المحدث : <span class="">حسن</span>
</strong>
```

The background is on the label's parent, not necessarily the value span. Pink examples use the same structure with `#FFB6C1`. Detailed search results also use `var(--dropdown_hover)` for the positive highlight. The inspected stylesheet defines this variable as light green in the light theme and translucent gray in the dark theme.

The specialist tab can return the same judgment in an unstyled `strong` with a `primary-text-color` span. The quick API returns judgment wording inside HTML in `ahadith.result`, without those backgrounds. Both yield `unmarked` when no recognized judgment highlight is present.

## Evidence and sample size

Fresh same-origin browser requests succeeded with HTTP 200. The six search phrases were الصلاة, الصيام, الزكاة, إنما الأعمال بالنيات, بر الوالدين, and الوضوء.

| Surface | Requests | Judgment observations |
| --- | --- | --- |
| Detailed `/hadith/search?q=…`, `#home` records | 6 | 173 |
| Specialist `/hadith/search?q=…&all`, `#specialist` records | 6 | 180 |
| Quick `/dorar_api.json?skey=…` | 6 | 90 |
| Total primary sample | 18 | 443 |

The 353 site observations contain 283 distinct record IDs. Quick API observations have no comparable extracted ID. Repeated judgments across surfaces are observations, not independent hadiths.

Exact whole-field wording occurred 70 times for صحيح, 4 for حسن, 62 for ضعيف, and 14 for موضوع in the primary sample. Compound حسن صحيح was verified separately on two record pages and related results.

Additional requests covered 20 individual/related pages, seven targeted grade cases, four `d[]=1..4` filter searches, and four Sharh/Usul/Asbab/alternate pages. These groups overlap in record identity. Five site CSS/JavaScript assets and the theme variable were inspected.

The degree-filter probes confirm that query groups are broader than the requested grades. A search filter must not supply a record's tone. The existing upstream fixtures supplied a second check with 2,737 judgment-label observations across 166 captured responses and 339 distinct judgment wordings; these also include repeated records.

Machine-readable evidence is in [observations.json](research/verdict-ui-2026-10-08/observations.json). It preserves URLs, wording, relevant attributes, timestamps where available, API observations, asset excerpts, and theme inspection. [checksums.json](research/verdict-ui-2026-10-08/checksums.json) identifies the four screenshots. Keep these research artifacts unchanged.

## Public API

Add and export exactly one new enum from the core package:

```dart
enum VerdictTone { positive, negative, unmarked }
```

| Value | Meaning |
| --- | --- |
| `positive` | The source judgment uses a recognized positive highlight. |
| `negative` | The source judgment uses a recognized negative highlight. |
| `unmarked` | No recognized highlight, missing markup, unsupported styling, ambiguous selection, or unknown value. |

Add an optional `verdictTone` constructor field, defaulting to `VerdictTone.unmarked`, to `Hadith`, `ExplainedHadith`, and `DetailedHadith`. Expose the getter through `HadithBase`. Preserve it in `ExplainedHadith.toDetailedHadith()`.

Add an optional `tone` field with the same default to the existing `Verdict`. Add `Citation.verdictTone` as a convenience getter returning `verdict?.tone ?? VerdictTone.unmarked`. Reuse the existing citation verdict rather than introducing another judgment model.

Add `Sharh.verdictTone` as a pass-through to its header hadith. Its embedded hadith and individual citations retain their own tones. Keep the existing string-valued `Sharh.verdict` unchanged.

The consumer API is simply:

```dart
final tone = hadith.verdictTone;
final sourceJudgment = hadith.hukm;

switch (tone) {
  case VerdictTone.positive:
    // Use the app's positive card style.
    break;
  case VerdictTone.negative:
    // Use the app's negative card style.
    break;
  case VerdictTone.unmarked:
    // Use the app's neutral card style.
    break;
}
```

This feature adds no exact-grade enum, scope enum, wording classifier, assessment object, judgment collection, public rule diagnostics, or classifier version. Existing `Verdict.classification`, `scope`, and `evidence` strings remain unchanged. `HadithDegree` remains the search-filter enum.

## Tone extraction

Use one package-private helper to read the judgment highlight from source markup. It must work without network access or Flutter.

1. Locate the actual judgment label within its own metadata block using the existing Arabic label matching. Inspect that label element and its value container before `removeHtml` cleanup.
2. Map `#e8f5e9` and the observed `var(--dropdown_hover)` token to `positive`; map `#FFB6C1` to `negative`.
3. Handle CSS property/value casing, whitespace, and equivalent literal RGB forms with a small parser. Do not implement a CSS cascade or resolve arbitrary stylesheet variables.
4. Return `unmarked` for every unsupported or ambiguous case. Missing or malformed styling must not reject a valid record.

For a record with multiple judgment fields, use the node supplying its current display judgment: the existing `hukm` selection for that model. For DetailedHadith this means a nonempty `explainGrade` first, otherwise `grade`. Track the existing fallback where `grade` was copied from `explainGrade`, so the supplying node is not lost. If the selected node cannot be established, return `unmarked`; do not combine tones from different fields.

Preserve current `hukm` behavior, including its placeholder handling. Fixing its precedence or exposing multiple structured judgments is outside this feature.

Tone comes only from an observed highlight. Do not infer it from words such as صحيح, حسن, ضعيف, موضوع, or كذاب, from book titles, or from query filters. An unstyled حسن therefore remains `unmarked`. A pink narrator criticism is `negative` because of its presentation; it does not become a fabrication classification.

Inspect only the judgment's label/value container. Ignore card backgrounds, unrelated ancestors, narration colors, links, and commentary. Unknown colors, unsupported gradients, and conflicting declarations return `unmarked`. The known CSS variable token produces the same tone in both themes, regardless of its computed RGB.

Keep all original wording and existing `rawMetadata.sourceHtml`. Do not fetch the site or stylesheets to fill a missing tone, and do not add new public provenance fields.

## Parser and endpoint integration

| Owner | Required change |
| --- | --- |
| `HadithParser.parseHadithInfo` | Carry the tone of the source node supplying the display judgment, including the existing grade fallback. |
| `RecordParser` | Set `DetailedHadith.verdictTone` for direct detail, detailed/specialist search, categories, and related results. |
| Quick API handling in `HadithService` | Use the same helper if a recognized source highlight exists; current unstyled responses yield `unmarked`. |
| `RecordParser.citation` | Set `Verdict.tone` from the citation's own judgment node. If no node is available, use `unmarked`. |
| `SharhParser` | Populate header and embedded narration/citation tones separately. |
| `HadithService.getUsul` | Populate tones only for explicit source judgment nodes belonging to the relevant citation. This is the active Usul parsing path; the legacy UsulHadithParser is unchanged. |
| Hadith model conversions | Preserve an already observed tone; otherwise use `unmarked`. |

Related, alternate, Asbab, and embedded records must not inherit a parent header's tone. A chain without its own highlighted judgment is unmarked. Parsing must give the same tone for `removeHtml: true` and `false`.

No extra HTTP request, database migration, LLM call, or Flutter initialization is required.

## Compatibility and saved data

- Keep existing required constructor parameters, strings, service return types, search-filter IDs, source-document text, offsets, hashes, and speaker annotations.
- Serialize the new enum using stable names. Missing, null, and unrecognized serialized values decode to `unmarked`, including an explicit converter/fallback where generated enum handling needs it.
- Historical six-field JSON still decodes. It receives `unmarked` when the new field is absent, even if its wording looks positive or negative. No migration or automatic refetch is required.
- Existing raw-response cache entries can be reparsed by the updated parser. This feature does not require raw-cache invalidation or a cache-format bump.
- Preserve the tone in model conversion and round-trip serialization. Callers replacing a source judgment manually must also reset or supply its tone; tone is stored source presentation, not derived from the new wording.
- Update equality/generated model output where the new fields require it. Do not modify generated sources by hand.
- Keep all existing Verdict enrichment data unchanged. An unfamiliar tone cannot cause a saved hadith to be discarded.

## Implementation sequence

1. Add `VerdictTone`, its export, and the model fields/getters/defaults. Regenerate changed model serialization.
2. Add the small private style reader and connect it to the existing judgment selection. Test the captured label fragments independently.
3. Populate tones across the parsers and conversions listed above, preserving record ownership and current text behavior.
4. Verify saved-data compatibility and service behavior, then update the English/Arabic docs and prepare both packages for release.

## Tests and acceptance criteria

Use captured source fragments with independently reviewed expected tones. Keep the tests focused on presentation.

| Test group | Required cases |
| --- | --- |
| Observed colors | Multiple green and pink records, including صحيح/حسن and ضعيف/موضوع |
| Unmarked sources | Unstyled حسن, specialist results, quick API responses, absent markup, unsupported colors |
| Style parsing | Parent-element background, known variable, case/whitespace/RGB variants, malformed/conflicting style |
| Judgment selection | Reordered labels, grade fallback, two different field tones, missing selected node |
| Ownership | Separate records, Sharh header/body, related results, Usul citations; no inherited parent tone |
| No wording inference | Positive-sounding unstyled text stays unmarked; pink narrator criticism stays negative solely from its style |
| Persistence | All three enum values round-trip; missing/null/future values become unmarked; historical JSON remains valid |
| Existing behavior | Original strings and document data unchanged; matching tone for both HTML-removal modes; no added HTTP calls |

Acceptance requires exactly three public tone values. All reviewed source highlights must map correctly, and every missing or unsupported signal must become `unmarked`. An app can style a card using `hadith.verdictTone` alone.

Verify fixture coverage across multiple records and surfaces; repeated observations are not independent hadiths. Run relevant core/model/parser tests, full package checks for release, and adapter/example checks. No runtime tests are needed for editing this plan alone.

## Documentation and release

Both package manifests are prepared as **0.7.0**. The adapter and example dependencies are aligned with that version. Neither package has been published during this task.

Update both packages' English and Arabic READMEs with the same content and working heading-based tables of contents. Document the three-value enum, the card-style example, and the unmarked fallback for quick API and older saved records. State that tone reproduces source presentation and does not classify exact grades. Preserve the source judgment text in examples.

Update changelogs and Dart documentation. Flutter examples must import `package:dorar_hadith/dorar_hadith.dart` explicitly; the adapter does not currently re-export the core API.

Use the existing package verification workflow and pinned toolchain. Regenerate model code, run core analysis/tests and minimum-SDK/platform checks, then adapter and example analysis/tests and the browser build. Align the adapter's hosted core dependency and release locks.

Stage isolated directories with `tool/prepare_release.dart` and run publication dry-runs for both packages. Exclude development overrides and research artifacts from published archives. When this release is requested, publish core first, validate the adapter against the hosted version, then publish the adapter and check both hosted consumers and rendered README links.

The Flutter adapter needs the aligned core dependency and verified documentation/examples. All tone parsing remains in the core package.

## Tawaq adoption

Replace card-color heuristics with a switch on `hadith.verdictTone`: positive, negative, or neutral for unmarked. Continue showing the existing source judgment text and attribution.

Existing saved records and quick API results may remain neutral because they lack a captured highlight. Do not use substring matching to fill that gap. Keep an embedded narration or citation's own tone when formatting it.

Tawaq adoption remains a separate task. Its application code is unchanged. The app lockfile was refreshed for the two local package versions; saved research evidence is unchanged.

## Audit fixes

The two code reviews identified eight issues. All are addressed in the 0.7.0 candidate:

| Finding | Implemented correction |
| --- | --- |
| Category metadata returned labels or truncated judgments | Read the complete text after the label separator; preserve the same complete value in raw metadata |
| Constructor maintenance could throw outside the caller's future | Keep construction lazy; await maintenance during writes and expired-row deletion during reads; reject operations after disposal |
| Failed reference decoding exposed partial maps | Build a temporary map and publish it only after all rows decode; failed loads remain retryable |
| HTTP-date Retry-After became a network error | Accept dates and nonnegative delay seconds; malformed headers retain the rate-limit exception with a fallback reset time |
| Memory cache ignored explicit TTLs | Apply overrides to direct, asynchronous and synchronous writes and return the effective expiry |
| Reference refresh dropped post-baseline history | Merge against the shipped JSON and database snapshots; retain missing IDs and historical names |
| Invalid CSS could become a recognized highlight | Validate color syntax before matching observed colors; malformed values remain unmarked |
| Highlighted sibling metadata lost its tone | Scope sibling values to their label and stop at the next metadata label |

Regression coverage includes every record in the captured category page, split judgment values, both recognized sibling colors, malformed colors, repeated failed reference initialization, explicit TTLs, awaitable maintenance errors, failed cache writes, both Retry-After formats, and refresh preservation across books, scholars and narrators. No reference assets or religious wording were edited.

The browser asset loader now uses the same `dart.library.js_interop` condition as the database implementation. The Flutter example compiles to WebAssembly.

## Implementation verification

Verified locally on Linux using Flutter 3.47.5 and Dart 3.13.4:

| Check | Result |
| --- | --- |
| Core analysis | No issues |
| Core suite | 440 tests pass, including the model/parser/service coverage and 17 audit regression tests |
| Reviewed tone fragments | 17 independent source records, tested with both HTML-removal modes |
| Flutter adapter analysis and tests | No issues; 7 tests pass |
| Flutter example analysis and tests | No issues; 1 test passes |
| Example browser build | Passes with `flutter build web --wasm` |
| README examples | Core and Flutter snippets compile; English/Arabic examples match |
| Documentation links | README, changelog and spec contents links checked |
| Core isolated publish dry run | 0 warnings; approximately 361 KB compressed |
| Adapter isolated publish dry run | 0 warnings; approximately 57 KB compressed; one local-dependency override hint |

The adapter dry run uses a staging-only override to the candidate core because hosted 0.7.0 is not yet available. The override is excluded from its archive. Resolve and validate the adapter against hosted core 0.7.0 after publishing core, before uploading the adapter. Minimum Dart 3.13.0 and Windows/macOS checks remain covered by the existing CI workflow and were not run locally.

Full Tawaq verification was also attempted. Analysis reports five existing type errors where historical ExplainedHadith values are passed to APIs requiring DetailedHadith, plus 451 informational diagnostics. Its suite passes 1,243 tests and fails three: the hadith detail provider and sharing tests have those type mismatches, and the checks harness cannot apply its historical Dorar test-storage patch. These failures are outside the tone implementation; the unchanged SDK HEAD already requires DetailedHadith and contains the client-test sources used by the harness.

The first broad test attempts encountered the system temporary-directory quota. Final package tests used an isolated temporary directory on the main disk. A resource-heavy retry also timed out in an existing database migration test; the final core run passed all 423 tests with concurrency 1 and a two-minute timeout. No test assertions or production database code were changed for these environmental failures.

After the audits, core analysis and the complete core suite were rerun. Adapter analysis/tests and example analysis/tests passed; the example WebAssembly build passed. The adapter initially used stale bundled assets from its existing build directory; a clean rebuild passed with the unchanged source assets and manifest hashes. Both isolated publication dry runs report zero warnings. Both packages were published on 8 October 2026. Core was uploaded first; adapter analysis and all 7 tests passed against hosted core 0.7.0 before adapter upload. The final adapter dry run had zero warnings and no dependency override hint.

Publication verification downloaded both hosted 0.7.0 archives and matched their English/Arabic READMEs, changelogs and manifests to the reviewed release directories. The adapter archive contains no dependency override. Both rendered pub.dev READMEs have working contents links. A hosted core consumer verified verdict-tone JSON serialization and offline reference asset loading.

A separate Flutter consumer resolved both packages from hosted pub.dev 0.7.0 without overrides. Its analysis passed and all 7 adapter integration tests passed, including bundled reference installation and cache setup.
