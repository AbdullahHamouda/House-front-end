class AppConfig {
  //  إعدادات السيرفر الخلفي | EN: Backend server
  static const String serverIp = '192.168.1.101';
  static const int serverPort = 8000;
  static const String apiPrefix = '/api';

  static String get baseUrl => 'http://$serverIp:$serverPort$apiPrefix';

  static String get storageBaseUrl => 'http://$serverIp:$serverPort/storage/';

  //   Also enables "Continue in Demo Mode" for failure scenarios
  static const bool demoModeDefault = false;

  //  توكن تجريبي مشان لو ما زبط التوكن الحقيقي | : Demo token for when real token doesn't work
  static const String demoToken = 'DEMO_TOKEN';
  //  لإجبار التطبيق يبدأ من شاشة تسجيل الدخول | For elevation (force start at login)
  static const bool forceStartAtLogin = true;
}
