import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000/api';

  static String get contactsUrl => '$baseUrl/contacts';
  static String get uploadsUrl => '$baseUrl/uploads';
  static String get statsUrl => '$baseUrl/contacts/stats';
}
