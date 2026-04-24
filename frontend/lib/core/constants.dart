/// App constants and configuration
class AppConstants {
  // API
  static const String baseUrl = 'http://localhost:8000/api/v1';
  static const Duration apiTimeout = Duration(seconds: 30);

  // Storage Keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String themeKey = 'app_theme';

  // Pagination
  static const int defaultPageSize = 20;

  // Chess
  static const int defaultAnalysisDepth = 18;
  static const int maxAnalysisDepth = 25;

  // UI
  static const double defaultPadding = 16.0;
  static const double cardBorderRadius = 16.0;
  static const double buttonBorderRadius = 12.0;
}
