# What the package covers on dorar.net

The hadith part of dorar.net was opened page by page in a browser on 2026-12-27. The package reads every feature that works without an account. Voice typing, the search box for other websites and features behind sign-in stay out.

Paths below start at `https://dorar.net`. "Test" names the test that proves the line, in the file it names. Tests read saved copies of Dorar's pages, so they show that the package reads those pages, not that the site is up today.

## Search

| Site feature | Endpoint | In the package | Test |
| --- | --- | --- | --- |
| Search hadiths | `/hadith/search?q=` | `searchHadithDetailed` | `search_matrix_contract_test.dart`: two-topic phrase matrix, every ordinary type and sort layout parse strictly |
| Specialist tab (للمتخصص) | `&all` | `specialist: true` | `verdict_tone_service_test.dart`: site, specialist and category results retain their own highlights |
| All words, any word, exact match | `st=` | `searchMethod` | `query_serializer_test.dart`: should serialize search method with same key for both endpoints |
| Words to leave out | `xclude=` | `exclude` | `query_serializer_test.dart`: should serialize exclude parameter with same key for both endpoints |
| Up to four extra phrases | `optional_phrase1=` to `4=` | `optionalPhrases` | `search_matrix_contract_test.dart`: two-topic phrase matrix, every ordinary type and sort layout parse strictly |
| Marfoo, qudsi, companions, with an explanation | `t[]=` | `types` | `search_matrix_contract_test.dart`: two-topic phrase matrix, every ordinary type and sort layout parse strictly |
| Degree, scholar, book, narrator | `d[]=`, `m[]=`, `s[]=`, `rawi[]=` | `degrees`, `scholarIds`, `bookIds`, `narratorChoiceIds` | `query_serializer_test.dart`: handles complex multi-filter query for site endpoint |
| Order by degree | `sort=degree` | `sort` | `search_matrix_contract_test.dart`: two-topic phrase matrix, every ordinary type and sort layout parse strictly |
| Ten pages at most | `page=` | `metadata.totalPages`, `hasNextPage` | `upstream_contract_test.dart`: category page eleven is served, ordinary search page eleven is rejected |
| Search inside explanations | `/hadith/search?t=3` | `searchSharhText` | `upstream_contract_test.dart`: explanation prose parses snippets without ordinary tabs |
| Quick public API | `/dorar_api.json?skey=` | `searchHadith` | `search_matrix_contract_test.dart`: quick matrix parses supported filters and does not invent identifiers or totals |
| Narrator suggestions | `/hadith/rawi?rawi=` | `referenceDiscovery.searchNarratorChoices` | `discovery_contract_test.dart`: all four autocomplete queries preserve raw alias choices with partial coverage |
| Books of the chosen scholars | `/hadith/sources-by-mohadith` | `referenceDiscovery.getBooksForScholars` | `discovery_contract_test.dart`: two scholar choices and their combined response preserve association context |
| Book and scholar menus | inside the search page | `bookRef`, `mohdithRef`, offline | `book_reference_test.dart`: knownBooks IDs and names match book.json |

## One hadith

| Site feature | Endpoint | In the package | Test |
| --- | --- | --- | --- |
| Hadith page | `/h/{id}` | `getHadithById` | `hadith_service_test.dart`: should fetch hadith by ID |
| Ruling highlight | same page | `verdictTone`, `rulings` | `reader_helpers_test.dart`: two rulings never share a tone |
| Explanation | `/hadith/sharh/{id}` | `getSharhById` | `source_contract_regression_test.dart`: all 24 explanation documents retain structure without assigning speakers |
| Word meanings and Quran links | same page | `documentParagraphs`, `RenderToken` | `reader_helpers_test.dart`: a word that Dorar explains carries its explanation |
| Similar hadiths | `/h/{id}?sims=1` | `getSimilarResult` | `hadith_service_test.dart`: should parse similar hadiths correctly |
| Authentic alternative | `/h/{id}?alts=1` | `getAlternates` | `upstream_contract_test.dart`: all 31 alternate records are retained, not just one per source |
| Sources with chains (أصول الحديث) | `/h/{id}?osoul=1`, `/h/{id}/osoul` | `getUsulHadith` | `hadith_service_test.dart`: should parse usul sources correctly |
| Circumstances (أسباب الورود) | `/h/{id}?asbab=1` | `getAsbab` | `upstream_contract_test.dart`: context citation remains distinct from requested record |
| Copy button | `/h/{id}?copy=1` | `hadith.getCopyText` **new** | `site_features_test.dart`: copy text is what the copy button gives |
| Share link | `/h/{id}` | `webUri` **new** | `reader_helpers_test.dart`: public pages use the addresses that work |
| Book card | `/hadith/book-card/{id}` | `book.getById` | `book_service_test.dart`: should fetch and parse book information correctly |
| Scholar card | `/hadith/mhd/{id}` | `mohdith.getById` | `mohdith_service_test.dart`: should fetch and parse mohdith information |

## Browsing

| Site feature | Endpoint | In the package | Test |
| --- | --- | --- | --- |
| Topics and topic search | `/hadith-category`, `/hadith-category/newcats` | `categories.getRoots`, `getChildren`, `search` | `discovery_contract_test.dart`: thematic roots, hierarchy and autocomplete use separate opaque identifiers |
| Hadiths of a topic | `/hadith-category/cat/{id}` | `categories.browse` | `upstream_contract_test.dart`: six topic pages preserve all records, glossary occurrences and relationship labels |
| Filters and order in a topic | `tt[]=`, `dd[]=`, `sort=degree` | `types`, `degrees`, `sort` **new** | `site_features_test.dart`: $name sends what the page sends |
| Widespread sayings that are not authentic | `/fake-hadith` | `inauthentic.browse`, `getById` **new** | `site_features_test.dart`: lists entries with their rulings and the last page |
| The authentic hadith instead | `/fake-hadith/{id}?alts=1` | `inauthentic.getAlternatives` **new** | `site_features_test.dart`: gives the authentic hadith offered in its place |
| Printed editions | `/hadith/refs` | `catalogue.getHadithEditions` **new** | `site_features_test.dart`: editions keep their own words |
| Explanation sources | `/hadith/sharh-refs` | `catalogue.getExplanationSources` **new** | `site_features_test.dart`: explanation sources and scholars |
| Scholar biographies | `/hadith/tarajem` | `catalogue.getScholarBiographies` **new** | `site_features_test.dart`: explanation sources and scholars |

## Official API

Dorar documents it at [api-services/hadith](https://dorar.net/api-services/hadith). It needs a token that Dorar gives after reviewing a request. There is no token yet, so these lines are proved only against the documented examples.

| Feature | Endpoint | In the package | Test |
| --- | --- | --- | --- |
| Search hadiths, with every filter | `/api/v1/hadith/search` | `DorarOfficialApi.search` **new** | `official_api_test.dart`: search sends the documented names and reads the example |
| Search explanations | `in=sharh` | `searchIn: OfficialSearchIn.sharh` **new** | `official_api_test.dart`: explanation search |
| One hadith with its additions | `/api/v1/hadith/{id}?include=` | `getById` **new** | `official_api_test.dart`: one hadith with its additions |
| Find a book or scholar | `/api/v1/hadith/filters/{field}` | `searchSources`, `searchScholars` **new** | `official_api_test.dart`: filters give choices that other searches accept |
| Documented errors | all | `DorarException` types **new** | `official_api_test.dart`: $status becomes a typed error that names the code |

## Not supported, on purpose

| Site feature | Why |
| --- | --- |
| Favorites, lists, reading position | They need a Dorar account. The app keeps its own. |
| Error reports and comments | They send a person's message to Dorar's staff. Open the page in a browser instead. |
| Voice typing | The browser does it, not Dorar. The app can use the phone's own. |
| Search box for other websites | It is a piece of HTML for web pages. |

## What changed since October

The October findings still hold. The search form has the same controls. The 774 book choices and 208 scholar choices in its menus are all in the package.

`https://dorar.net/sharh/{id}` answers 404. The page is `/hadith/sharh/{id}`.

## Access

Dorar refuses clients that do not look like a browser: a plain request got 403 for both the search page and the quick API. The package sends browser-style headers, and that is why it works. Dorar can close this at any time, and the package then throws `DorarAccessDeniedException`. The official API is the permitted way in.

## Other encyclopedias

None of these is in the package. The official API has a search for six of them, with the same token and terms.

| Encyclopedia | Official API | Recommendation |
| --- | --- | --- |
| Tafsir (التفسير) | `/api/v1/tafseer/search` | First, if Tawaq wants one: it fits beside the Quran and the hadith explanations. |
| Fiqh (الفقهية) | `/api/v1/feqhia/search` | Second. Its answers need their full context, so plan the screen first. |
| Manners (الآداب), character (الأخلاق) | `/api/v1/aadab/search`, `/api/v1/alakhlaq/search` | Later. Both are small and easy to read in an app. |
| Creed (العقدية) | `/api/v1/aqeeda/search` | Later. |
| History (التاريخية) | `/api/v1/history/search` | Later. |
| Religions, sects, principles of fiqh, fiqh maxims, Arabic language | none | Leave out. The only way is to read the pages, and the API terms forbid scraping. |

Build them only with a token, and as a separate package. They have no record, ruling or narrator, so they share almost nothing with the hadith models.
