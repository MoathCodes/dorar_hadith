import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'hadith.dart';
import 'result_details.dart';
import 'source_content.dart';
part 'inauthentic_narration.g.dart';

/// An entry from Dorar's «أحاديث منتشرة لا تصح»: a widespread saying that its
/// reviewers ruled is not authentic.
///
/// These entries have their own ids, separate from hadith record ids. One entry
/// can hold several narrations. Always show [ruling] beside [text].
@JsonSerializable(explicitToJson: true)
class InauthenticNarration extends Equatable {
  const InauthenticNarration({
    required this.id,
    required this.text,
    required this.ruling,
    required this.uri,
    required this.content,
    this.hasAuthenticAlternative = false,
    this.provenance,
  });
  final String id;

  /// The entry without the list number or dash that the page prints first.
  final String text;

  /// The ruling in Dorar's words, such as `كذب موضوع`.
  final String ruling;

  /// The entry's public page.
  final Uri uri;
  final SourcedDocument content;

  /// Whether Dorar lists an authentic hadith on the same subject.
  final bool hasAuthenticAlternative;
  final ResultProvenance? provenance;

  @override
  List<Object?> get props => [
    id,
    text,
    ruling,
    uri,
    content,
    hasAuthenticAlternative,
    provenance,
  ];
  factory InauthenticNarration.fromJson(Map<String, dynamic> json) =>
      _$InauthenticNarrationFromJson(json);
  Map<String, dynamic> toJson() => _$InauthenticNarrationToJson(this);
}

/// An entry with the authentic hadiths Dorar offers in its place.
@JsonSerializable(explicitToJson: true)
class AuthenticAlternatives extends Equatable {
  const AuthenticAlternatives({required this.source, required this.hadiths});
  final InauthenticNarration source;

  /// In Dorar's order. Empty when the entry has no alternative.
  final List<DetailedHadith> hadiths;

  @override
  List<Object?> get props => [source, hadiths];
  factory AuthenticAlternatives.fromJson(Map<String, dynamic> json) =>
      _$AuthenticAlternativesFromJson(json);
  Map<String, dynamic> toJson() => _$AuthenticAlternativesToJson(this);
}
