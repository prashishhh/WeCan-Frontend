/// The two ways to look for people.
enum PeopleView { list, cards }

/// Remembers which one the person used last. It says nothing about anybody,
/// so it may be kept in the plain preferences of the phone.
abstract interface class PeopleViewStore {
  Future<PeopleView> read();

  Future<void> write(PeopleView view);
}
