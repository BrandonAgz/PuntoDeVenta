import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../models/product.dart';

class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  /*
   * Android Emulator:
   * http://10.0.2.2:8000/api/v1
   *
   * Dispositivo físico:
   * http://IP_DE_TU_COMPUTADORA:8000/api/v1
   */
  static const String baseUrl = 'http://10.0.105.65:8000/api/v1';

  Future<Map<String, String>> _headers() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw const ApiException('No existe una sesión activa.');
    }

    final String? token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw const ApiException('No fue posible obtener el token JWT.');
    }

    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  String _responseBody(http.Response response) {
    return utf8.decode(response.bodyBytes);
  }

  String _extractError(http.Response response) {
    try {
      final dynamic data = jsonDecode(_responseBody(response));

      if (data is Map<String, dynamic>) {
        final dynamic detail = data['detail'];

        if (detail is String) {
          return detail;
        }

        if (detail is List) {
          return detail
              .map(
                (dynamic error) => error is Map<String, dynamic>
                    ? error['msg'].toString()
                    : error.toString(),
              )
              .join('\n');
        }
      }
    } catch (_) {
      // Se utilizará el mensaje genérico.
    }

    return 'Ocurrió un error al comunicarse '
        'con el servidor.';
  }

  Future<List<Product>> getProducts() async {
    final response = await http.get(
      Uri.parse('$baseUrl/products'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(response));
    }

    final Map<String, dynamic> data =
        jsonDecode(_responseBody(response)) as Map<String, dynamic>;

    final List<dynamic> items = data['items'] as List<dynamic>;

    return items
        .map((dynamic item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> getSummary() async {
    final response = await http.get(
      Uri.parse('$baseUrl/products/summary'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(response));
    }

    return jsonDecode(_responseBody(response)) as Map<String, dynamic>;
  }

  Future<Product> createProduct(Map<String, dynamic> product) async {
    final response = await http.post(
      Uri.parse('$baseUrl/products'),
      headers: await _headers(),
      body: jsonEncode(product),
    );

    if (response.statusCode != 201) {
      throw ApiException(_extractError(response));
    }

    return Product.fromJson(
      jsonDecode(_responseBody(response)) as Map<String, dynamic>,
    );
  }

  Future<Product> updateProduct(
    String productId,
    Map<String, dynamic> product,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/products/$productId'),
      headers: await _headers(),
      body: jsonEncode(product),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(response));
    }

    return Product.fromJson(
      jsonDecode(_responseBody(response)) as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> sellProduct(
    String productId,
    int quantity,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/products/$productId/sell'),
      headers: await _headers(),
      body: jsonEncode({'quantity': quantity}),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(response));
    }

    return jsonDecode(_responseBody(response)) as Map<String, dynamic>;
  }

  Future<void> deleteProduct(String productId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/products/$productId'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(response));
    }
  }
}
