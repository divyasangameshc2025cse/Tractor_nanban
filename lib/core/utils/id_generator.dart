import 'package:uuid/uuid.dart';

class IdGenerator {
  IdGenerator._();

  static const Uuid _uuid = Uuid();

  /// Generates a globally unique UUID v4 string to prevent ID collisions
  /// across multiple devices during backup/restore merge.
  static String nextId() => _uuid.v4();
}

