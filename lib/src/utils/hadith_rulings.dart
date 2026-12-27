import '../constants/verdict_tone.dart';
import '../models/hadith.dart';
import '../parsers/record_parser.dart';

/// Whether Dorar supplied [value]. It prints `-` where a field is unknown.
bool hasSourceValue(String? value) =>
    value != null &&
    value.trim().isNotEmpty &&
    !RegExp(r'^[-–—ـ]+$').hasMatch(value.trim());

/// The source field a ruling came from.
enum RulingField {
  /// درجة الحديث, or the only ruling when the source shows one.
  grade,

  /// خلاصة حكم المحدث, when it says something other than the grade.
  summary,
}

/// One ruling in the source's own words, with that ruling's own highlight.
class SourceRuling {
  const SourceRuling({
    required this.field,
    required this.text,
    this.tone = VerdictTone.unmarked,
  });
  final RulingField field;
  final String text;
  final VerdictTone tone;

  @override
  bool operator ==(Object other) =>
      other is SourceRuling &&
      field == other.field &&
      text == other.text &&
      tone == other.tone;
  @override
  int get hashCode => Object.hash(field, text, tone);
  @override
  String toString() => 'SourceRuling(${field.name}, ${tone.name}, $text)';
}

extension HadithRulings on HadithBase {
  /// Every ruling the source supplied, in source order and without repeats.
  ///
  /// Nothing is inferred: missing rulings are left out, and [SourceRuling.tone]
  /// is the highlight Dorar gave that exact ruling.
  List<SourceRuling> get rulings {
    final detailed = switch (this) {
      final DetailedHadith record => record,
      _ => null,
    };
    final summary = detailed?.explainGrade;
    final distinct = hasSourceValue(summary) && summary != grade;
    return List.unmodifiable([
      if (hasSourceValue(grade))
        SourceRuling(
          field: RulingField.grade,
          text: grade,
          tone: distinct ? RecordParser.gradeTone(detailed!) : verdictTone,
        ),
      if (distinct)
        SourceRuling(
          field: RulingField.summary,
          text: summary!,
          tone: verdictTone,
        ),
    ]);
  }
}
