class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://sitecrew.uk',
  );

  static String get origin => apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
}

String? resolveMediaUrl(String? path) {
  if (path == null) return null;
  final value = path.trim();
  if (value.isEmpty) return null;
  if (value.startsWith('http://') || value.startsWith('https://')) return value;
  if (value.startsWith('/')) return '${AppConfig.origin}$value';
  return '${AppConfig.origin}/$value';
}

bool isVideoUrl(String url) {
  final path = url.toLowerCase().split('?').first;
  return path.endsWith('.mp4') ||
      path.endsWith('.mov') ||
      path.endsWith('.webm') ||
      path.endsWith('.m4v');
}
