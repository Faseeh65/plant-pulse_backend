import '../config/api_config.dart';

class AppConstants {
  static const String supabaseUrl = 'https://djodyvuqzaeawaxtcvtq.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_8JUrSHybNH5TTjqUOssW1g_nR4wwM5q';

  // FastAPI inference server
  static const String inferenceBaseUrl = ApiConfig.baseUrl;

  // Supply with --dart-define=OPENWEATHER_API_KEY=... for release builds.
  static const String openWeatherApiKey = '';
}
