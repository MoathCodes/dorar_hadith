import '../http/endpoints.dart';
import '../utils/validators.dart';
import 'book_item.dart';
import 'mohdith_item.dart';
import 'rawi_item.dart';
import 'hadith.dart';
import 'result_details.dart';

/// An opaque upstream identifier. Equality includes the identifier domain.
sealed class DorarId {
  const DorarId._(this.value);
  final String value;
  String toJson() => value;
  @override
  String toString() => value;
  @override
  bool operator ==(Object other) =>
      other is DorarId &&
      runtimeType == other.runtimeType &&
      value == other.value;
  @override
  int get hashCode => Object.hash(runtimeType, value);
}

String _validate(String value, RegExp pattern, String domain) {
  if (!pattern.hasMatch(value)) {
    throw ArgumentError.value(value, domain, 'Invalid identifier');
  }
  return value;
}

T? _tryParse<T extends DorarId>(String? value, T Function(String) create) {
  if (value == null) return null;
  try {
    return create(value);
  } on ArgumentError {
    return null;
  }
}

final class HadithRecordId extends DorarId {
  HadithRecordId(String value)
    : super._(_validate(value, Validators.hadithIdPattern, 'hadithId'));
  factory HadithRecordId.fromJson(String value) => HadithRecordId(value);

  /// The ID, or null when [value] is missing or not a valid one.
  static HadithRecordId? tryParse(String? value) =>
      _tryParse(value, HadithRecordId.new);

  /// The record's public page.
  Uri get webUri => Uri.parse('${DorarEndpoints.baseUrl}/h/$value');
}

final class SharhId extends DorarId {
  SharhId(String value)
    : super._(_validate(value, RegExp(r'^[1-9][0-9]*$'), 'sharhId'));
  factory SharhId.fromJson(String value) => SharhId(value);

  /// The ID, or null when [value] is missing or not a valid one.
  static SharhId? tryParse(String? value) => _tryParse(value, SharhId.new);

  /// The explanation's public page.
  Uri get webUri => Uri.parse('${DorarEndpoints.baseUrl}/hadith/sharh/$value');
}

final class BookId extends DorarId {
  BookId(String value)
    : super._(_validate(value, RegExp(r'^[0-9]+$'), 'bookId'));
  factory BookId.fromJson(String value) => BookId(value);

  /// The ID, or null when [value] is missing or not a valid one.
  static BookId? tryParse(String? value) => _tryParse(value, BookId.new);
}

final class ScholarId extends DorarId {
  ScholarId(String value)
    : super._(_validate(value, RegExp(r'^[0-9]+$'), 'scholarId'));
  factory ScholarId.fromJson(String value) => ScholarId(value);

  /// The ID, or null when [value] is missing or not a valid one.
  static ScholarId? tryParse(String? value) => _tryParse(value, ScholarId.new);

  /// The scholar's public page.
  Uri get webUri => Uri.parse('${DorarEndpoints.baseUrl}/hadith/mhd/$value');
}

final class NarratorChoiceId extends DorarId {
  NarratorChoiceId(String value)
    : super._(_validate(value, RegExp(r'^[0-9]+$'), 'narratorChoiceId'));
  factory NarratorChoiceId.fromJson(String value) => NarratorChoiceId(value);

  /// The ID, or null when [value] is missing or not a valid one.
  static NarratorChoiceId? tryParse(String? value) =>
      _tryParse(value, NarratorChoiceId.new);
}

final class CategoryId extends DorarId {
  CategoryId(String value)
    : super._(_validate(value, RegExp(r'^[^\s/?#]+$'), 'categoryId'));
  factory CategoryId.fromJson(String value) => CategoryId(value);

  /// The ID, or null when [value] is missing or not a valid one.
  static CategoryId? tryParse(String? value) =>
      _tryParse(value, CategoryId.new);

  /// The topic's public page.
  Uri get webUri => Uri.parse(
    '${DorarEndpoints.baseUrl}/hadith-category/cat/${Uri.encodeComponent(value)}',
  );
}

/// The site's parent-category selector value, distinct from a leaf ID.
final class CategorySelector {
  CategorySelector(this.value) {
    if (value.trim().isEmpty) throw ArgumentError('Empty category selector');
  }
  final String value;
}

extension BookIdentifier on BookItem {
  BookId get typedId => BookId(id);
}

extension ScholarIdentifier on MohdithItem {
  ScholarId get typedId => ScholarId(id);
}

extension NarratorChoiceIdentifier on RawiItem {
  NarratorChoiceId get typedId => NarratorChoiceId(id);
}

extension RecordIdentifiers on DetailedHadith {
  /// Null when the record has no ID, or one Dorar could not have issued.
  HadithRecordId? get recordId => HadithRecordId.tryParse(hadithId);
  BookId? get sourceId => BookId.tryParse(bookId);
  ScholarId? get gradingScholarId => ScholarId.tryParse(mohdithId);

  /// The record's public page, or null without an ID.
  Uri? get webUri => recordId?.webUri;

  /// The explanation to open for this record, from current or older fields.
  SharhId? get explanationId =>
      SharhId.tryParse(explanationReference?.id ?? sharhMetadata?.id);

  /// Whether Dorar offers this record's sources (أصول الحديث), from current or
  /// older fields.
  bool get offersUsul =>
      hasUsulHadith || usulAvailability == Availability.advertised;
}
