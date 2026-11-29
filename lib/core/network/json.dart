typedef Json = Map<String, Object?>;

Json object(Object? value) => (value as Map).cast<String, Object?>();
List<T> objects<T>(Object? value, T Function(Json) decode) =>
    (value as List).map((e) => decode(object(e))).toList(growable: false);

extension JsonFields on Json {
  int integer(String key) => (this[key] as num).toInt();
  int? optionalInt(String key) => (this[key] as num?)?.toInt();
  double number(String key) => (this[key] as num).toDouble();
  double? optionalNumber(String key) => (this[key] as num?)?.toDouble();
  String text(String key) => this[key] as String;
  String? optionalText(String key) => this[key] as String?;
  bool boolean(String key) => this[key] as bool;
  DateTime instant(String key) => DateTime.parse(text(key));
}

class ApiPage<T> {
  const ApiPage({
    required this.page,
    required this.pageSize,
    required this.hasNextPage,
    required this.items,
  });
  factory ApiPage.fromJson(Json json, T Function(Json) decode) => ApiPage(
    page: json.integer('page'),
    pageSize: json.integer('pageSize'),
    hasNextPage: json.boolean('hasNextPage'),
    items: objects(json['items'], decode),
  );
  final int page;
  final int pageSize;
  final bool hasNextPage;
  final List<T> items;
}
