# Moving from 0.7.0 to 0.8.0

Most apps change two things: one `switch` over errors, and their dependency versions. Saved hadiths, bookmarks and the cache still open.

```yaml
dependencies:
  dorar_hadith: ^0.8.0
  dorar_hadith_flutter: ^0.8.0
```

Coming from 0.5.x? Read [the 0.6.0 guide](MIGRATION_0_6_0.md) first.

## Contents

- [What can break](#what-can-break)
- [Saved data](#saved-data)
- [Code you can delete](#code-you-can-delete)

## What can break

**A refused request has its own error.** Dorar answers 401 or 403 when it refuses a client. That was a `DorarNetworkException`, so apps told people to check their connection. It is now `DorarAccessDeniedException`. A `switch` that lists every `DorarException` stops compiling until you add it:

```dart
DorarAccessDeniedException() => 'Dorar refused the request',
```

Code that catches `DorarNetworkException` no longer catches a refusal.

**A record ID that Dorar could not have issued is null.** `record.recordId`, `sourceId` and `gradingScholarId` threw an `ArgumentError` for a damaged saved ID. They now return null, as they already did for a missing one. `HadithRecordId` also accepts `-` and `_`, which `getHadithById` always accepted.

**Topic listings lost their leading dash.** Dorar prints `- ` before each hadith in a topic. `categories.browse` kept it in `hadith`; now it doesn't. The source text in `content` is unchanged.

**Explanation snippets lost their result number.** `SharhSnippet.text` started with `1 - ` and ended with blank lines. Now it is only the excerpt. `document` is unchanged.

**More records say that they have sources.** Dorar links them as `/h/{id}/osoul` on some pages. Those links were missed, so `hasUsulHadith` was false there.

**`getChildren` gives `https://dorar.net` addresses.** They were `https://www.dorar.net`. Both open the same page.

## Saved data

- JSON saved by any earlier version opens. New fields are optional.
- A topic record saved by 0.7.0 loses only its leading dash when it is read. Nothing else in the text changes. A record saved with `removeHtml: false` keeps its source HTML, dash included.
- When `DetailedHadith.fromJson` rejects a damaged record, `DetailedHadith.recoverFromJson` returns its plain fields as they were saved.
- Quick-search bookmarks keyed by book, number, narrator and `hashCode` are found with `hadith.matchesRecordKey(oldKey)`. Those old keys leave out the scholar, so compare the `recordKey` of the saved record itself when you have it. A record with a Dorar ID matches only that ID. Save `hadith.recordKey` from now on.
- The cache keeps its format and its file.

## Code you can delete

| If your app does this                                     | Use this                                                        |
| --------------------------------------------------------- | --------------------------------------------------------------- |
| Builds a key for bookmarks                                | `hadith.recordKey`, `hadith.matchesRecordKey(key)`              |
| Compares two copies of a record                           | `record.hasSameContentAs(other)`                                |
| Strips the dash before a topic's hadith                   | Nothing: `hadith.hadith` is clean                               |
| Treats `-` as an empty field                              | `hasSourceValue(value)`                                         |
| Works out which rulings to show, and the color of each    | `hadith.rulings`                                                |
| Finds search words in vocalized text                      | `findArabicMatches(text, query)`                                |
| Splits an explanation into paragraphs                     | `documentParagraphs(document)`                                  |
| Reads links and word meanings out of annotations          | `token.link`, `token.glossary`                                  |
| Trims the bar before an explanation link                  | `explanationReference.label`                                    |
| Writes Dorar page addresses                               | `record.webUri`, `SharhId(id).webUri`, `CategoryId(id).webUri`  |
| Catches errors from ID constructors                       | `HadithRecordId.tryParse(value)`, and the same on every ID type |
| Checks old and new fields for an explanation or sources   | `record.explanationId`, `record.offersUsul`                     |
| Turns a category badge into a topic                       | `category.toThematicCategory()`                                 |
| Repeats the limit of four phrases, or the empty-search rule | `Validators.maxOptionalPhrases`, `params.hasQuery`            |

`https://dorar.net/sharh/{id}` answers 404. The page is `https://dorar.net/hadith/sharh/{id}`, which `SharhId.webUri` gives.
