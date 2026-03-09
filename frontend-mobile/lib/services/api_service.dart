import 'dart:io';
import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../models/contact.dart';

class ApiService {
  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true,
    ));
  }

  // ─── CONTACTOS ──────────────────────────────────────────────────────────────

  Future<ContactsResponse> getContacts({
    String? q,
    Area? area,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'limit': limit,
        if (q != null && q.isNotEmpty) 'q': q,
        if (area != null) 'area': area.label,
      };

      final response = await _dio.get('/contacts', queryParameters: params);
      return ContactsResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Contact> getContact(String id) async {
    try {
      final response = await _dio.get('/contacts/$id');
      return Contact.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Contact> createContact(Contact contact) async {
    try {
      final response = await _dio.post('/contacts', data: contact.toJson());
      return Contact.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Contact> updateContact(String id, Contact contact) async {
    try {
      final response =
          await _dio.patch('/contacts/$id', data: contact.toJson());
      return Contact.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> deleteContact(String id) async {
    try {
      await _dio.delete('/contacts/$id');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getStats() async {
    try {
      final response = await _dio.get('/contacts/stats');
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ─── UPLOADS ────────────────────────────────────────────────────────────────

  Future<ProcessImageResult> uploadScreenshot(File imageFile) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.path.split('/').last,
        ),
      });

      final response = await _dio.post(
        '/uploads/screenshot',
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          receiveTimeout: const Duration(seconds: 90),
        ),
      );

      return ProcessImageResult.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ─── MANEJO DE ERRORES ──────────────────────────────────────────────────────

  Exception _handleError(DioException e) {
    if (e.response != null) {
      final data = e.response!.data;
      final statusCode = e.response!.statusCode;

      if (statusCode == 409) {
        // Conflicto - número duplicado
        final errorField = data is Map ? data['error'] : null;
        final msg = errorField is Map
            ? (errorField['message'] ?? errorField ?? 'Número ya registrado')
            : (errorField ?? 'Número ya registrado');
        final contactoExistente = errorField is Map ? errorField['contactoExistente'] : null;
        return ConflictException(msg.toString(), contactoExistente);
      }

      final errorField = data is Map ? data['error'] : null;
      final message = errorField is Map
          ? (errorField['message'] ?? errorField ?? 'Error del servidor')
          : (errorField ?? (data is Map ? data['message'] : null) ?? 'Error del servidor');
      return ApiException(message.toString(), statusCode ?? 500);
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ApiException('Tiempo de conexión agotado. Verifique su conexión.', 0);
    }

    return ApiException('Error de red: ${e.message}', 0);
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ConflictException implements Exception {
  final String message;
  final dynamic existingContact;

  ConflictException(this.message, this.existingContact);

  @override
  String toString() => message;
}
