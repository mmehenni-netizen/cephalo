import 'package:uuid/uuid.dart';

const Uuid _uuid = Uuid();

/// Generates a standard 36-character UUID v4 string.
String generateUuidV4() => _uuid.v4();
