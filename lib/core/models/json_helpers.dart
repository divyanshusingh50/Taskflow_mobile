Object? readObjectId(Map<dynamic, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  if (value is Map) return value['_id'] ?? value['id'];
  return value?.toString();
}

Object? readIdOrFallback(Map<dynamic, dynamic> json, String key) {
  return json['_id'] ?? json['id'];
}
