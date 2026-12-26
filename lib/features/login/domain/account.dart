/// The signed-in person, as `GET /api/v1/users/me` describes them.
final class Account {
  const Account({required this.id, required this.displayName});

  final String id;
  final String displayName;

  // Keeps the name out of logs and error reports.
  @override
  String toString() => 'Account(<hidden>)';
}
