/// A decoded JSON object.
typedef Json = Map<String, Object?>;

/// Reads typed values. A whole number can arrive as an `int` or a `double`,
/// depending on the platform.
extension JsonReader on Json {
  /// The number at [key].
  double number(String key) => (this[key]! as num).toDouble();

  /// The number at [key], if there is one.
  double? numberOrNull(String key) => (this[key] as num?)?.toDouble();

  /// The whole number at [key].
  int integer(String key) => (this[key]! as num).toInt();

  /// The whole number at [key], if there is one.
  int? integerOrNull(String key) => (this[key] as num?)?.toInt();

  /// The text at [key].
  String string(String key) => this[key]! as String;

  /// The text at [key], if there is one.
  String? stringOrNull(String key) => this[key] as String?;

  /// The time at [key], if there is one.
  DateTime? timeOrNull(String key) => switch (stringOrNull(key)) {
    null => null,
    final time => DateTime.parse(time),
  };

  /// The object at [key].
  Json object(String key) => this[key]! as Json;

  /// The object at [key], if there is one.
  Json? objectOrNull(String key) => this[key] as Json?;

  /// The texts at [key].
  List<String> strings(String key) => (this[key]! as List).cast<String>();

  /// The objects at [key], each read with [read].
  List<T> objects<T>(String key, T Function(Json json) read) => [
    for (final item in this[key]! as List) read(item as Json),
  ];
}
