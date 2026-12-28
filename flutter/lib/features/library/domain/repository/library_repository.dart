import '../entities/library_snapshot.dart';

/// قرارداد کتابخانه شخصی روی دستگاه.
abstract class LibraryRepository {
  Stream<void> get changes;

  Future<LibrarySnapshot> load();
}
