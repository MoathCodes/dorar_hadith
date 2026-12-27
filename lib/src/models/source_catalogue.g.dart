// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'source_catalogue.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SourceEdition _$SourceEditionFromJson(Map<String, dynamic> json) =>
    SourceEdition(
      title: json['title'] as String,
      author: json['author'] as String,
      editor: json['editor'] as String,
      publisher: json['publisher'] as String,
      edition: json['edition'] as String,
      year: EditionDate.fromJson(json['year'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$SourceEditionToJson(SourceEdition instance) =>
    <String, dynamic>{
      'title': instance.title,
      'author': instance.author,
      'editor': instance.editor,
      'publisher': instance.publisher,
      'edition': instance.edition,
      'year': instance.year.toJson(),
    };

ScholarBiography _$ScholarBiographyFromJson(Map<String, dynamic> json) =>
    ScholarBiography(
      name: json['name'] as String,
      biography: json['biography'] as String,
    );

Map<String, dynamic> _$ScholarBiographyToJson(ScholarBiography instance) =>
    <String, dynamic>{'name': instance.name, 'biography': instance.biography};
