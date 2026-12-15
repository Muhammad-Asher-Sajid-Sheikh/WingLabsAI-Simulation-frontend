/// Logged-in user ka data. Profile, certificate (naam), points, streak
/// sab isi user se jurenge.
class AuthUser {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;

  const AuthUser({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
  });
}

/// Auth ka koi bhi error (galat password, email already used, network...).
/// UI sirf `message` dikhata hai, isliye backend ke errors yahan convert karo.
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}
