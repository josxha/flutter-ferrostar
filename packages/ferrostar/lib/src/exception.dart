/// Thrown when the engine rejects its input, such as a routing response that
/// it can't parse.
final class const FerrostarException(
  /// What went wrong.
  final String message,
) implements Exception {
  @override
  String toString() => 'FerrostarException: $message';
}
