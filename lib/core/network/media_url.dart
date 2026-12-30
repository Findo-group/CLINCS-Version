/// A picture's address as the app can open it. The server sends its own
/// files as «/storage/…», on its host and outside the API's path (Q-55).
/// Anything else is kept as it came.
String? mediaUrl(Object? value, {required String baseUrl}) {
  if (value is! String || value.isEmpty) return null;
  if (!value.startsWith('/') || value.startsWith('//')) return value;
  return Uri.parse(baseUrl).resolve(value).toString();
}
