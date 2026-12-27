/// The site's visual treatment of a judgment, independent of its wording.
///
/// This describes a source highlight, not an exact hadith grade. Missing or
/// unsupported styling is [unmarked].
enum VerdictTone {
  /// A recognized positive judgment highlight.
  positive,

  /// A recognized negative judgment highlight.
  negative,

  /// No recognized highlight, including unknown or unavailable styling.
  unmarked,
}
