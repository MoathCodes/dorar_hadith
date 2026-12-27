// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inauthentic_narration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InauthenticNarration _$InauthenticNarrationFromJson(
  Map<String, dynamic> json,
) => InauthenticNarration(
  id: json['id'] as String,
  text: json['text'] as String,
  ruling: json['ruling'] as String,
  uri: Uri.parse(json['uri'] as String),
  content: SourcedDocument.fromJson(json['content'] as Map<String, dynamic>),
  hasAuthenticAlternative: json['hasAuthenticAlternative'] as bool? ?? false,
  provenance: json['provenance'] == null
      ? null
      : ResultProvenance.fromJson(json['provenance'] as Map<String, dynamic>),
);

Map<String, dynamic> _$InauthenticNarrationToJson(
  InauthenticNarration instance,
) => <String, dynamic>{
  'id': instance.id,
  'text': instance.text,
  'ruling': instance.ruling,
  'uri': instance.uri.toString(),
  'content': instance.content.toJson(),
  'hasAuthenticAlternative': instance.hasAuthenticAlternative,
  'provenance': instance.provenance?.toJson(),
};

AuthenticAlternatives _$AuthenticAlternativesFromJson(
  Map<String, dynamic> json,
) => AuthenticAlternatives(
  source: InauthenticNarration.fromJson(json['source'] as Map<String, dynamic>),
  hadiths: (json['hadiths'] as List<dynamic>)
      .map((e) => DetailedHadith.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$AuthenticAlternativesToJson(
  AuthenticAlternatives instance,
) => <String, dynamic>{
  'source': instance.source.toJson(),
  'hadiths': instance.hadiths.map((e) => e.toJson()).toList(),
};
