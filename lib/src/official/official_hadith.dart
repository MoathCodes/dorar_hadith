import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import '../constants/hadith_degree.dart';
import '../models/hadith.dart';
import '../models/identifiers.dart';
import '../models/result_details.dart';
import '../models/sharh_metadata.dart';
part 'official_hadith.g.dart';

/// What the official API can add to a hadith card.
enum OfficialInclude {
  /// The explanation of this very hadith.
  sharh('sharh'),

  /// Its sources with their chains (أصول الحديث).
  osoul('osoul'),

  /// Similar hadiths.
  similar('similar'),

  /// Authentic alternatives.
  alternatives('alt'),

  /// The explanation of a related hadith, when this one has none of its own.
  linkedSharh('linked_sharh');

  const OfficialInclude(this.value);
  final String value;
}

/// Pages on Dorar's site about a search result, not API addresses.
@JsonSerializable()
class OfficialSiteLinks extends Equatable {
  const OfficialSiteLinks({
    this.sharh,
    this.similar,
    this.osoul,
    this.alternatives,
  });

  /// This may explain a related hadith instead of this one.
  final Uri? sharh;
  final Uri? similar;
  final Uri? osoul;
  @JsonKey(name: 'alt')
  final Uri? alternatives;

  @override
  List<Object?> get props => [sharh, similar, osoul, alternatives];
  factory OfficialSiteLinks.fromJson(Map<String, dynamic> json) =>
      _$OfficialSiteLinksFromJson(json);
  Map<String, dynamic> toJson() => _$OfficialSiteLinksToJson(this);
}

/// A hadith from Dorar's official API.
///
/// Dorar's terms ask you to show [grade] whenever you show [text], to name
/// الدرر السنية, and to keep [url] visible and clickable. They forbid rewording,
/// shortening or inferring a ruling.
@JsonSerializable(explicitToJson: true, includeIfNull: false)
class OfficialHadith extends Equatable {
  const OfficialHadith({
    required this.id,
    required this.text,
    required this.narrator,
    required this.muhaddith,
    required this.source,
    required this.pageOrNumber,
    required this.grade,
    required this.url,
    this.degreeId,
    this.takhrij,
    this.includeNames = const [],
    this.siteLinks = const OfficialSiteLinks(),
    this.sharhId,
    this.sharh,
    this.sharhExcerpt,
    this.osoul = const [],
    this.similar = const [],
    this.alternatives = const [],
    this.linkedSharh,
  });
  final String id;

  /// With `highlight: true` this holds `<em>` around each match.
  /// [plainText] does not.
  final String text;
  @JsonKey(defaultValue: '')
  final String narrator;
  @JsonKey(defaultValue: '')
  final String muhaddith;
  @JsonKey(defaultValue: '')
  final String source;
  @JsonKey(name: 'page_or_number', defaultValue: '')
  final String pageOrNumber;

  /// The scholar's ruling in Dorar's words, such as `[صحيح]`.
  final String grade;
  final Uri url;

  /// Dorar's own class for the ruling. [degree] gives it a name.
  @JsonKey(name: 'degree')
  final int? degreeId;
  final String? takhrij;

  /// What `getById` could add, in Dorar's words. [includes] gives them names.
  @JsonKey(name: 'includes')
  final List<String> includeNames;
  @JsonKey(name: 'services')
  final OfficialSiteLinks siteLinks;

  /// The explanation that matched, when searching explanations.
  @JsonKey(name: 'sharh_id', fromJson: _id)
  final String? sharhId;
  final String? sharh;

  /// About 300 characters around the first match.
  @JsonKey(name: 'sharh_excerpt')
  final String? sharhExcerpt;

  /// Each source as one text: its reference, a line break, then its chain.
  final List<String> osoul;
  final List<OfficialHadith> similar;
  @JsonKey(name: 'alt')
  final List<OfficialHadith> alternatives;

  /// The related hadith, whose [sharh] explains this one too.
  @JsonKey(name: 'linked_sharh')
  final OfficialHadith? linkedSharh;

  /// Null when Dorar sent no class, or one this version does not know.
  HadithDegree? get degree =>
      degreeId == null ? null : HadithDegree.fromId('$degreeId');

  /// Names this version does not know are left out.
  Set<OfficialInclude> get includes => {
    for (final include in OfficialInclude.values)
      if (includeNames.contains(include.value)) include,
  };

  String get plainText => text.replaceAll(RegExp('</?em>'), '');

  /// The same record as the type that site search returns, for one shared card.
  ///
  /// The highlight tone stays unmarked: the API sends no colours, and this
  /// package does not work out a tone from [degree] or the wording.
  ///
  /// Read [sharh], [linkedSharh] and [osoul] from this object: `getById` sends
  /// an explanation without the id that the other type needs.
  DetailedHadith toDetailedHadith() => DetailedHadith(
    hadith: plainText,
    rawi: narrator,
    mohdith: muhaddith,
    book: source,
    numberOrPage: pageOrNumber,
    grade: grade,
    takhrij: takhrij,
    hadithId: id,
    hasSimilarHadith:
        similar.isNotEmpty || includes.contains(OfficialInclude.similar),
    hasAlternateHadithSahih:
        alternatives.isNotEmpty ||
        includes.contains(OfficialInclude.alternatives),
    hasUsulHadith: _hasOsoul,
    usulAvailability: _hasOsoul
        ? Availability.advertised
        : Availability.unknown,
    hasSharhMetadata: _siteSharhId != null,
    sharhMetadata: _siteSharhId == null
        ? null
        : SharhMetadata(
            id: _siteSharhId!,
            isContainSharh: sharh != null,
            sharh: sharh,
          ),
  );

  bool get _hasOsoul =>
      osoul.isNotEmpty || includes.contains(OfficialInclude.osoul);

  String? get _siteSharhId =>
      sharhId ??
      SharhId.tryParse(siteLinks.sharh?.pathSegments.lastOrNull)?.value;

  @override
  List<Object?> get props => [
    id,
    text,
    narrator,
    muhaddith,
    source,
    pageOrNumber,
    grade,
    url,
    degreeId,
    takhrij,
    includeNames,
    siteLinks,
    sharhId,
    sharh,
    sharhExcerpt,
    osoul,
    similar,
    alternatives,
    linkedSharh,
  ];
  factory OfficialHadith.fromJson(Map<String, dynamic> json) =>
      _$OfficialHadithFromJson(json);
  Map<String, dynamic> toJson() => _$OfficialHadithToJson(this);
}

// Dorar's page names this field but does not show whether it is a number.
String? _id(Object? value) => value?.toString();
