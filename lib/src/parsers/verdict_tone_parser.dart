import 'package:html/dom.dart' as dom;

import '../constants/verdict_tone.dart';

// Only the observed label/value containers supply presentation evidence.
VerdictTone parseVerdictTone(
  dom.Element label, {
  Iterable<dom.Element>? values,
}) {
  VerdictTone? observed;
  final valueNodes = values ?? label.children;
  for (final element in [label, ...valueNodes]) {
    final style = element.attributes['style'] ?? '';
    for (final declaration in style.split(';')) {
      final separator = declaration.indexOf(':');
      if (separator < 0) {
        if (RegExp(
          r'^\s*background(?:-color)?\b',
          caseSensitive: false,
        ).hasMatch(declaration)) {
          return VerdictTone.unmarked;
        }
        continue;
      }
      final property = declaration.substring(0, separator).trim().toLowerCase();
      if (property.startsWith('background-') &&
          property != 'background-color') {
        return VerdictTone.unmarked;
      }
      if (property != 'background-color' && property != 'background') continue;
      final value = declaration
          .substring(separator + 1)
          .trim()
          .replaceFirst(RegExp(r'\s*!important\s*$', caseSensitive: false), '')
          .trim();
      final tone = _colorTone(value);
      if (tone == VerdictTone.unmarked ||
          (observed != null && observed != tone)) {
        return VerdictTone.unmarked;
      }
      observed = tone;
    }
  }
  return observed ?? VerdictTone.unmarked;
}

VerdictTone _colorTone(String value) {
  // CSS custom property names are case-sensitive.
  if (RegExp(r'^var\(\s*--dropdown_hover\s*\)$').hasMatch(value)) {
    return VerdictTone.positive;
  }
  var color = value.toLowerCase();
  final rgb = RegExp(
    r'^(rgb|rgba)\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})(?:\s*,\s*(1(?:\.0+)?|100%))?\s*\)$',
  ).firstMatch(color);
  if (rgb != null) {
    if ((rgb[1] == 'rgba') != (rgb[5] != null)) return VerdictTone.unmarked;
    final channels = [for (var i = 2; i <= 4; i++) int.parse(rgb[i]!)];
    if (channels.any((channel) => channel > 255)) return VerdictTone.unmarked;
    color =
        '#${channels.map((c) => c.toRadixString(16).padLeft(2, '0')).join()}';
  }
  return switch (color) {
    '#e8f5e9' ||
    '#e8f5e9ff' ||
    'rgb(232,245,233)' ||
    'rgba(232,245,233,1)' ||
    'rgba(232,245,233,1.0)' ||
    'rgba(232,245,233,100%)' => VerdictTone.positive,
    '#ffb6c1' ||
    '#ffb6c1ff' ||
    'rgb(255,182,193)' ||
    'rgba(255,182,193,1)' ||
    'rgba(255,182,193,1.0)' ||
    'rgba(255,182,193,100%)' => VerdictTone.negative,
    _ => VerdictTone.unmarked,
  };
}
