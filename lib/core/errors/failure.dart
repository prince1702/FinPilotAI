/// Immutable error value passed across domain and presentation boundaries.
class Failure {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() =>
      code == null ? 'Failure: $message' : 'Failure($code): $message';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Failure &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          code == other.code;

  @override
  int get hashCode => Object.hash(message, code);
}
