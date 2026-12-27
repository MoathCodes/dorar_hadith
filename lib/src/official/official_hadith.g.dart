// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'official_hadith.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OfficialSiteLinks _$OfficialSiteLinksFromJson(Map<String, dynamic> json) =>
    OfficialSiteLinks(
      sharh: json['sharh'] == null ? null : Uri.parse(json['sharh'] as String),
      similar: json['similar'] == null
          ? null
          : Uri.parse(json['similar'] as String),
      osoul: json['osoul'] == null ? null : Uri.parse(json['osoul'] as String),
      alternatives: json['alt'] == null
          ? null
          : Uri.parse(json['alt'] as String),
    );

Map<String, dynamic> _$OfficialSiteLinksToJson(OfficialSiteLinks instance) =>
    <String, dynamic>{
      'sharh': instance.sharh?.toString(),
      'similar': instance.similar?.toString(),
      'osoul': instance.osoul?.toString(),
      'alt': instance.alternatives?.toString(),
    };

OfficialHadith _$OfficialHadithFromJson(
  Map<String, dynamic> json,
) => OfficialHadith(
  id: json['id'] as String,
  text: json['text'] as String,
  narrator: json['narrator'] as String? ?? '',
  muhaddith: json['muhaddith'] as String? ?? '',
  source: json['source'] as String? ?? '',
  pageOrNumber: json['page_or_number'] as String? ?? '',
  grade: json['grade'] as String,
  url: Uri.parse(json['url'] as String),
  degreeId: (json['degree'] as num?)?.toInt(),
  takhrij: json['takhrij'] as String?,
  includeNames:
      (json['includes'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  siteLinks: json['services'] == null
      ? const OfficialSiteLinks()
      : OfficialSiteLinks.fromJson(json['services'] as Map<String, dynamic>),
  sharhId: _id(json['sharh_id']),
  sharh: json['sharh'] as String?,
  sharhExcerpt: json['sharh_excerpt'] as String?,
  osoul:
      (json['osoul'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  similar:
      (json['similar'] as List<dynamic>?)
          ?.map((e) => OfficialHadith.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  alternatives:
      (json['alt'] as List<dynamic>?)
          ?.map((e) => OfficialHadith.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  linkedSharh: json['linked_sharh'] == null
      ? null
      : OfficialHadith.fromJson(json['linked_sharh'] as Map<String, dynamic>),
);

Map<String, dynamic> _$OfficialHadithToJson(OfficialHadith instance) =>
    <String, dynamic>{
      'id': instance.id,
      'text': instance.text,
      'narrator': instance.narrator,
      'muhaddith': instance.muhaddith,
      'source': instance.source,
      'page_or_number': instance.pageOrNumber,
      'grade': instance.grade,
      'url': instance.url.toString(),
      'degree': ?instance.degreeId,
      'takhrij': ?instance.takhrij,
      'includes': instance.includeNames,
      'services': instance.siteLinks.toJson(),
      'sharh_id': ?instance.sharhId,
      'sharh': ?instance.sharh,
      'sharh_excerpt': ?instance.sharhExcerpt,
      'osoul': instance.osoul,
      'similar': instance.similar.map((e) => e.toJson()).toList(),
      'alt': instance.alternatives.map((e) => e.toJson()).toList(),
      'linked_sharh': ?instance.linkedSharh?.toJson(),
    };
