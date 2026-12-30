/// Immutable representation of the currently authenticated user.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    required this.emailVerified,
    this.displayName,
    this.providerIds = const [],
  });

  final String uid;
  final String email;
  final String? displayName;
  final bool emailVerified;
  final List<String> providerIds;

  String get initials {
    final source = (displayName?.trim().isNotEmpty == true)
        ? displayName!.trim()
        : email.trim();
    if (source.isEmpty) return 'FP';
    final parts = source.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    return source.substring(0, source.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          email == other.email &&
          displayName == other.displayName &&
          emailVerified == other.emailVerified &&
          _listEquals(providerIds, other.providerIds);

  @override
  int get hashCode => Object.hash(
        uid,
        email,
        displayName,
        emailVerified,
        Object.hashAll(providerIds),
      );
}

bool _listEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
