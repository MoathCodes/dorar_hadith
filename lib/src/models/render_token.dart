import 'source_content.dart';

/// A source substring for custom renderers. Speaker is absent without confirmed evidence.
class RenderToken {
  const RenderToken({
    required this.range,
    required this.text,
    required this.blockKind,
    this.annotations = const [],
    this.attribution,
  });
  final TextRange range;
  final String text;
  final BlockKind blockKind;
  final List<InlineAnnotation> annotations;
  final AttributionAnnotation? attribution;

  /// The web page this text links to, if any.
  Uri? get link => annotations
      .map((a) => a.uri)
      .where(
        (uri) => uri != null && (uri.isScheme('https') || uri.isScheme('http')),
      )
      .firstOrNull;

  /// The source's own explanation of this word, if any.
  InlineAnnotation? get glossary =>
      annotations.where((a) => a.definition != null).firstOrNull;
}

/// One block of a document, ready to lay out: no separators or blank edges.
class DocumentParagraph {
  const DocumentParagraph({
    required this.kind,
    required this.range,
    required this.tokens,
  });
  final BlockKind kind;

  /// Where the trimmed text sits in [SourcedDocument.sourceText].
  final TextRange range;
  final List<RenderToken> tokens;
  String get text => tokens.map((token) => token.text).join();
}

/// Splits [document] into its source blocks and trims the space around each.
///
/// The wording inside a paragraph is untouched. [commentaryOnly] and
/// [reviewedAttributions] work as they do in [documentRenderTokens].
List<DocumentParagraph> documentParagraphs(
  SourcedDocument document, {
  List<AttributionAnnotation> reviewedAttributions = const [],
  bool commentaryOnly = false,
}) {
  final tokens = documentRenderTokens(
    document,
    reviewedAttributions: reviewedAttributions,
    commentaryOnly: commentaryOnly,
  );
  final paragraphs = <DocumentParagraph>[];
  for (final block in document.blocks) {
    final raw = block.range.extract(document.sourceText);
    final start = block.range.start + raw.length - raw.trimLeft().length;
    final end = block.range.end - (raw.length - raw.trimRight().length);
    if (block.kind == BlockKind.separator || end <= start) continue;
    final trimmed = <RenderToken>[];
    for (final token in tokens) {
      if (token.range.start >= end || token.range.end <= start) continue;
      final range = TextRange(
        token.range.start.clamp(start, end),
        token.range.end.clamp(start, end),
      );
      trimmed.add(
        RenderToken(
          range: range,
          text: range.extract(document.sourceText),
          blockKind: token.blockKind,
          annotations: token.annotations,
          attribution: token.attribution,
        ),
      );
    }
    if (trimmed.isEmpty) continue;
    paragraphs.add(
      DocumentParagraph(
        kind: block.kind,
        range: TextRange(start, end),
        tokens: List.unmodifiable(trimmed),
      ),
    );
  }
  return List.unmodifiable(paragraphs);
}

/// Split at structural and annotation boundaries without normalizing wording.
List<RenderToken> documentRenderTokens(
  SourcedDocument document, {
  List<AttributionAnnotation> reviewedAttributions = const [],
  bool commentaryOnly = false,
}) {
  document.validateAttributions(reviewedAttributions);
  final tokens = <RenderToken>[];
  for (final block in document.blocks) {
    if (commentaryOnly &&
        {
          BlockKind.narration,
          BlockKind.citation,
          BlockKind.chain,
          BlockKind.separator,
        }.contains(block.kind)) {
      continue;
    }
    final annotations = document.annotations
        .where(
          (a) =>
              a.range.start < block.range.end &&
              a.range.end > block.range.start,
        )
        .toList();
    final attributions = reviewedAttributions
        .where(
          (a) =>
              a.isConfirmed &&
              a.range.start < block.range.end &&
              a.range.end > block.range.start,
        )
        .toList();
    final boundaries = <int>{block.range.start, block.range.end};
    for (final range in [
      ...annotations.map((a) => a.range),
      ...attributions.map((a) => a.range),
    ]) {
      if (!range.isValidFor(document.sourceText)) {
        throw ArgumentError('Invalid annotation range');
      }
      boundaries.add(range.start.clamp(block.range.start, block.range.end));
      boundaries.add(range.end.clamp(block.range.start, block.range.end));
    }
    final ordered = boundaries.toList()..sort();
    if (block.kind == BlockKind.separator) {
      tokens.add(
        RenderToken(range: block.range, text: '', blockKind: block.kind),
      );
    }
    for (var i = 1; i < ordered.length; i++) {
      final range = TextRange(ordered[i - 1], ordered[i]);
      tokens.add(
        RenderToken(
          range: range,
          text: range.extract(document.sourceText),
          blockKind: block.kind,
          annotations: List.unmodifiable(
            annotations.where(
              (a) => a.range.start <= range.start && a.range.end >= range.end,
            ),
          ),
          attribution: attributions
              .where(
                (a) => a.range.start <= range.start && a.range.end >= range.end,
              )
              .firstOrNull,
        ),
      );
    }
  }
  return List.unmodifiable(tokens);
}
