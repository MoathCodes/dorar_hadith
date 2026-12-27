import 'package:freezed_annotation/freezed_annotation.dart';

import '../constants/verdict_tone.dart';
import 'hadith_category.dart';
import 'source_content.dart';
import 'result_details.dart';
import 'sharh_metadata.dart';

part 'hadith.freezed.dart';
part 'hadith.g.dart';

/// Represents a hadith with all Dorar-specific metadata.
@freezed
abstract class DetailedHadith with _$DetailedHadith, HadithBase {
  const factory DetailedHadith({
    required String hadith,
    required String rawi,
    required String mohdith,
    required String book,
    required String numberOrPage,
    required String grade,
    @JsonKey(unknownEnumValue: VerdictTone.unmarked)
    @Default(VerdictTone.unmarked)
    VerdictTone verdictTone,
    String? mohdithId,
    String? bookId,
    String? explainGrade,
    String? takhrij,
    String? hadithId,
    SourcedDocument? content,
    @Default([]) List<SourceMetadataField> rawMetadata,
    ExplanationReference? explanationReference,
    @Default(Availability.unknown) Availability usulAvailability,
    @Default(Availability.unknown) Availability asbabAvailability,
    String? asbabDorar,
    ResultProvenance? provenance,

    /// Thematic categories (التصنيف الموضوعي) for this hadith.
    @Default([]) List<HadithCategory> categories,
    @Default(false) bool hasSimilarHadith,
    @Default(false) bool hasAlternateHadithSahih,
    @Default(false) bool hasUsulHadith,
    String? similarHadithDorar,
    String? alternateHadithSahihDorar,
    String? usulHadithDorar,
    @Default(false) bool hasSharhMetadata,
    SharhMetadata? sharhMetadata,
  }) = _DetailedHadith;
  factory DetailedHadith.fromJson(Map<String, dynamic> json) =>
      _withoutListingDash(_$DetailedHadithFromJson(json));

  const DetailedHadith._();

  /// Reads a saved record whose structured content no longer opens.
  ///
  /// [DetailedHadith.fromJson] rejects a record when its document hash or shape
  /// is wrong. This keeps only the plain fields, exactly as saved, so the reader
  /// still gets the hadith and its rulings. It returns null when a required
  /// field is missing. Keep the original JSON: this copy is incomplete.
  static DetailedHadith? recoverFromJson(Map<String, dynamic> json) {
    final fields = <String, dynamic>{
      for (final name in const [
        'hadith',
        'rawi',
        'mohdith',
        'book',
        'numberOrPage',
        'grade',
        'explainGrade',
        'takhrij',
        'hadithId',
        'mohdithId',
        'bookId',
        'verdictTone',
      ])
        if (json[name] case final String value) name: value,
    };
    const required = [
      'hadith',
      'rawi',
      'mohdith',
      'book',
      'numberOrPage',
      'grade',
    ];
    return required.every(fields.containsKey)
        ? DetailedHadith.fromJson(fields)
        : null;
  }

  @override
  String get hukm => (explainGrade != null && explainGrade!.trim().isNotEmpty)
      ? explainGrade!
      : grade;
}

/// Lightweight hadith variant that carries takhrij and sharh availability.
@freezed
abstract class ExplainedHadith with _$ExplainedHadith, HadithBase {
  const factory ExplainedHadith({
    required String hadith,
    required String rawi,
    required String mohdith,
    required String book,
    required String numberOrPage,
    required String grade,
    @JsonKey(unknownEnumValue: VerdictTone.unmarked)
    @Default(VerdictTone.unmarked)
    VerdictTone verdictTone,
    String? takhrij,
    @Default(false) bool hasSharhMetadata,
  }) = _ExplainedHadith;
  factory ExplainedHadith.fromJson(Map<String, dynamic> json) =>
      _$ExplainedHadithFromJson(json);

  /// Convert historical content without fetching or inventing new fields.
  DetailedHadith toDetailedHadith() => DetailedHadith(
    hadith: hadith,
    rawi: rawi,
    mohdith: mohdith,
    book: book,
    numberOrPage: numberOrPage,
    grade: grade,
    verdictTone: verdictTone,
    takhrij: takhrij,
    hasSharhMetadata: hasSharhMetadata,
  );
  const ExplainedHadith._();
}

/// Lightweight hadith record returned by the public Dorar API.
@freezed
abstract class Hadith with _$Hadith, HadithBase {
  const factory Hadith({
    required String hadith,
    required String rawi,
    required String mohdith,
    required String book,
    required String numberOrPage,
    required String grade,
    @JsonKey(unknownEnumValue: VerdictTone.unmarked)
    @Default(VerdictTone.unmarked)
    VerdictTone verdictTone,
  }) = _Hadith;
  factory Hadith.fromJson(Map<String, dynamic> json) => _$HadithFromJson(json);

  const Hadith._();
}

/// Records saved before 0.8.0 kept the dash that topic listings print first.
DetailedHadith _withoutListingDash(DetailedHadith record) {
  final uri = record.provenance?.sourceUri ?? record.content?.sourceUri;
  if (uri?.path.startsWith('/hadith-category/cat/') != true) return record;
  // With `removeHtml: false` the app asked for the source as it is.
  if (record.hadith == record.content?.sourceHtml) return record;
  return record.copyWith(
    hadith: record.hadith.replaceFirst(RegExp(r'^\s*-\s+'), ''),
  );
}

mixin HadithBase {
  String get book;
  String get grade;
  String get hadith;

  /// Unified verdict accessor.
  String get hukm => grade;

  /// The source judgment's highlight, or unmarked when unavailable.
  ///
  /// Changing a source judgment manually also requires resetting or supplying
  /// its tone. The tone is not inferred from [hukm].
  VerdictTone get verdictTone => VerdictTone.unmarked;
  String get mohdith;
  String get numberOrPage;

  String get rawi;
}
