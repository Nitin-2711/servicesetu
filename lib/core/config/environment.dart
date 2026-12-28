class Environment {
  static const mode = String.fromEnvironment(
    'APP_MODE',
    defaultValue: 'unconfigured',
  );
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isDemo => mode == 'demo';
  static bool get isProduction => mode == 'production';
  static bool get hasSupabaseConfig =>
      isValidSupabaseConfig(url: supabaseUrl, anonKey: supabaseAnonKey);

  static bool isValidSupabaseConfig({
    required String url,
    required String anonKey,
  }) {
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();
    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) return false;
    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null || !uri.hasAuthority) return false;
    final isSecure = uri.scheme == 'https';
    final isLocalHttp =
        uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1');
    if (!isSecure && !isLocalHttp) return false;
    // Reject obvious service_role keys in client builds.
    if (trimmedKey.toLowerCase().contains('service_role')) return false;
    return true;
  }
}
