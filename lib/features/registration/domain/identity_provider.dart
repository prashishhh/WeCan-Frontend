/// An outside account people can sign up or sign in with. The name of each
/// value ("apple", "google") is the identifier the backend expects.
enum IdentityProvider {
  apple,
  google;

  /// The provider with the backend's identifier [name], or null.
  static IdentityProvider? tryParse(String? name) => values.asNameMap()[name];
}
