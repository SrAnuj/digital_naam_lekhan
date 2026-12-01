import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _raw = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://sankalp.premierwebtechservices.com/api/v1/',
  );

  /// On the Android emulator, localhost refers to the emulator itself.
  /// 10.0.2.2 points to the host PC.
  static String get baseUrl {
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        _raw.contains('localhost')) {
      return _raw.replaceFirst('localhost', '10.0.2.2');
    }
    return _raw.endsWith('/') ? _raw : '$_raw/';
  }
}
