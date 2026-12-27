import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'source_content.dart';
part 'source_catalogue.g.dart';

/// A printed edition that Dorar relies on.
///
/// Values are Dorar's own, including `بدون` where it records none. The page has
/// no book ids, so match an edition to a book by id elsewhere, not by title.
@JsonSerializable(explicitToJson: true)
class SourceEdition extends Equatable {
  const SourceEdition({
    required this.title,
    required this.author,
    required this.editor,
    required this.publisher,
    required this.edition,
    required this.year,
  });
  final String title;
  final String author;

  /// المحقق.
  final String editor;
  final String publisher;
  final String edition;
  final EditionDate year;

  @override
  List<Object?> get props => [title, author, editor, publisher, edition, year];
  factory SourceEdition.fromJson(Map<String, dynamic> json) =>
      _$SourceEditionFromJson(json);
  Map<String, dynamic> toJson() => _$SourceEditionToJson(this);
}

/// Dorar's short biography of a scholar whose rulings it cites.
///
/// The page has no scholar ids. For a scholar whose id you know, use
/// `MohdithService.getById`.
@JsonSerializable()
class ScholarBiography extends Equatable {
  const ScholarBiography({required this.name, required this.biography});
  final String name;
  final String biography;

  @override
  List<Object?> get props => [name, biography];
  factory ScholarBiography.fromJson(Map<String, dynamic> json) =>
      _$ScholarBiographyFromJson(json);
  Map<String, dynamic> toJson() => _$ScholarBiographyToJson(this);
}
