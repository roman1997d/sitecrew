class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://sitecrew.uk',
  );

  static String get origin => apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
}

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return {};
}

List<dynamic> asList(dynamic value) => value is List ? value : const [];

int asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse('${value ?? ''}') ?? 0;
}

bool asBool(dynamic value) => value == true || value == 'true' || value == 1;

String asString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final text = '$value'.trim();
  return text.isEmpty ? fallback : text;
}

bool sameId(dynamic value, String id) => '${value ?? ''}' == id;

String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty && part != '&' && part != 'and')
      .toList();
  if (parts.isEmpty) return 'SC';
  if (parts.length == 1) {
    final word = parts.first;
    return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }
  return ('${parts.first[0]}${parts.last[0]}').toUpperCase();
}

String timeAgo(dynamic raw, {DateTime? now}) {
  final parsed = DateTime.tryParse('$raw');
  if (parsed == null) return '';
  final moment = now ?? DateTime.now();
  final delta = moment.difference(parsed.toLocal());
  if (delta.inMinutes < 1) return 'Just now';
  if (delta.inMinutes < 60) return '${delta.inMinutes}m';
  if (delta.inHours < 24) return '${delta.inHours}h';
  if (delta.inDays < 7) return '${delta.inDays}d';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final local = parsed.toLocal();
  return '${local.day} ${months[local.month - 1]}';
}

String friendlyDate(DateTime date) {
  const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${days[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
}

String? resolveMedia(String? path) {
  if (path == null) return null;
  final value = path.trim();
  if (value.isEmpty) return null;
  if (value.startsWith('http://') || value.startsWith('https://')) return value;
  if (value.startsWith('/')) return '${AppConfig.origin}$value';
  return '${AppConfig.origin}/$value';
}

String? firstMedia(dynamic raw) {
  if (raw is! List || raw.isEmpty) return null;
  final first = raw.first;
  if (first is String) return resolveMedia(first);
  if (first is Map) return resolveMedia(asString(first['url'], fallback: asString(first['src'])));
  return null;
}

List<String> asStrings(dynamic value) {
  return asList(value).map((item) => asString(item)).where((item) => item.isNotEmpty).toList();
}
