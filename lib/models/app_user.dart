/// The signed-in account, independent of the authentication backend.
///
/// Screens and providers depend on this model instead of a backend-specific
/// type (such as Firebase's `User`), so the backend can be swapped or faked
/// in tests without touching the UI.
class AppUser {
  /// Stable unique id from the auth backend. Also used to scope local data.
  final String uid;
  final String email;

  /// Name chosen at sign-up or in Edit Profile. May be empty.
  final String displayName;
  final bool emailVerified;

  /// When the account was created, if the backend reports it.
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.email,
    this.displayName = '',
    this.emailVerified = false,
    this.createdAt,
  });

  @override
  String toString() => 'AppUser(uid: $uid, verified: $emailVerified)';
}
