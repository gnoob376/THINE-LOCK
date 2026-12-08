
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/customer.dart';

// আগের THINE LOCK Firebase Configuration
const String firebaseApiKey =
    'AIzaSyC4nFByaSeoSIjyUH7Y18ou6ZmBGx9kW68';
const String firebaseProjectId = 'thine-lock';

class FirebaseService {
  static String? token;
  static String? email;
  static String? refreshToken;

  static const storage = FlutterSecureStorage();

  static String get _baseUrl =>
      'https://firestore.googleapis.com/v1/projects/'
      '$firebaseProjectId/databases/(default)/documents';

  // ---------------- AUTH LOGIN ----------------

  static Future<bool> login(
    String userEmail,
    String password,
  ) async {
    try {
      final url = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/'
        'accounts:signInWithPassword?key=$firebaseApiKey',
      );

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': userEmail.trim(),
          'password': password,
          'returnSecureToken': true,
        }),
      );

      if (response.statusCode != 200) return false;

      final data = jsonDecode(response.body);

      token = data['idToken'];
      refreshToken = data['refreshToken'];
      email = data['email'];

      await storage.write(
        key: 'refreshToken',
        value: refreshToken,
      );
      await storage.write(
        key: 'adminEmail',
        value: email,
      );

      return token != null;
    } catch (_) {
      return false;
    }
  }

  // ---------------- RESTORE SESSION ----------------

  static Future<bool> restoreSession() async {
    try {
      final savedRefreshToken =
          await storage.read(key: 'refreshToken');

      final savedEmail =
          await storage.read(key: 'adminEmail');

      if (savedRefreshToken == null ||
          savedRefreshToken.isEmpty) {
        return false;
      }

      final url = Uri.parse(
        'https://securetoken.googleapis.com/v1/'
        'token?key=$firebaseApiKey',
      );

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': savedRefreshToken,
        },
      );

      if (response.statusCode != 200) return false;

      final data = jsonDecode(response.body);

      token = data['id_token'];
      refreshToken = data['refresh_token'];
      email = savedEmail;

      await storage.write(
        key: 'refreshToken',
        value: refreshToken,
      );

      return token != null;
    } catch (_) {
      return false;
    }
  }

  // ---------------- LOGOUT ----------------

  static Future<void> logout() async {
    token = null;
    email = null;
    refreshToken = null;

    await storage.delete(key: 'refreshToken');
    await storage.delete(key: 'adminEmail');
  }

  static Map<String, String> get _headers => {
        'Authorization': 'Bearer ${token ?? ''}',
        'Content-Type': 'application/json',
      };

  // ---------------- FIRESTORE HELPERS ----------------

  static Map<String, dynamic> _encodeFields(
    Map<String, dynamic> data,
  ) {
    return {
      for (final entry in data.entries)
        entry.key: {
          'stringValue': entry.value?.toString() ?? '',
        },
    };
  }

  static Map<String, dynamic> _decodeFields(
    Map<String, dynamic>? fields,
  ) {
    final result = <String, dynamic>{};

    if (fields == null) return result;

    for (final entry in fields.entries) {
      final value = entry.value;

      if (value is Map) {
        result[entry.key] =
            value['stringValue'] ??
            value['integerValue'] ??
            value['doubleValue'] ??
            value['booleanValue'] ??
            '';
      }
    }

    return result;
  }

  // ---------------- CUSTOMERS: GET ----------------

  static Future<List<Customer>> getCustomers() async {
    final customers = <Customer>[];
    String? nextPageToken;

    try {
      do {
        final query = <String, String>{
          'pageSize': '100',
        };

        if (nextPageToken != null) {
          query['pageToken'] = nextPageToken;
        }

        final url = Uri.parse('$_baseUrl/customers')
            .replace(queryParameters: query);

        final response = await http.get(
          url,
          headers: _headers,
        );

        if (response.statusCode != 200) {
          throw Exception('Customer load failed: ${response.body}');
        }

        final data = jsonDecode(response.body);

        for (final doc in data['documents'] ?? []) {
          final id = doc['name'].toString().split('/').last;
          final fields = _decodeFields(doc['fields']);

          customers.add(Customer.fromMap(id, fields));
        }

        nextPageToken = data['nextPageToken'];
      } while (nextPageToken != null);

      return customers;
    } catch (_) {
      rethrow;
    }
  }

  // ---------------- CUSTOMERS: ADD ----------------

  static Future<String> addCustomer(Customer customer) async {
    final url = Uri.parse('$_baseUrl/customers');

    final response = await http.post(
      url,
      headers: _headers,
      body: jsonEncode({
        'fields': _encodeFields(customer.toMap()),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Customer save failed: ${response.body}');
    }

    final data = jsonDecode(response.body);
    return data['name'].toString().split('/').last;
  }

  // ---------------- CUSTOMERS: UPDATE ----------------

  static Future<void> updateCustomer(Customer customer) async {
    if (customer.id.isEmpty) {
      throw Exception('Customer ID missing');
    }

    final url = Uri.parse(
      '$_baseUrl/customers/${customer.id}',
    ).replace(
      queryParameters: {
        'updateMask.fieldPaths': customer.toMap().keys.toList(),
      },
    );

    final response = await http.patch(
      url,
      headers: _headers,
      body: jsonEncode({
        'fields': _encodeFields(customer.toMap()),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Customer update failed: ${response.body}');
    }
  }

  // ---------------- CUSTOMERS: DELETE ----------------

  static Future<void> deleteCustomer(String customerId) async {
    final url = Uri.parse(
      '$_baseUrl/customers/$customerId',
    );

    final response = await http.delete(
      url,
      headers: _headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 204) {
      throw Exception('Customer delete failed: ${response.body}');
    }
  }

  // ---------------- PRODUCTS: GET ----------------

  static Future<List<Map<String, String>>> getProducts() async {
    final products = <Map<String, String>>[];
    String? nextPageToken;

    do {
      final query = <String, String>{
        'pageSize': '100',
      };

      if (nextPageToken != null) {
        query['pageToken'] = nextPageToken;
      }

      final url = Uri.parse('$_baseUrl/products')
          .replace(queryParameters: query);

      final response = await http.get(
        url,
        headers: _headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Product load failed: ${response.body}');
      }

      final data = jsonDecode(response.body);

      for (final doc in data['documents'] ?? []) {
        final fields = _decodeFields(doc['fields']);

        products.add({
          'id': doc['name'].toString().split('/').last,
          'modelName': fields['modelName']?.toString() ?? '',
          'ram': fields['ram']?.toString() ?? '',
          'storage': fields['storage']?.toString() ?? '',
          'cashPrice': fields['cashPrice']?.toString() ?? '',
        });
      }

      nextPageToken = data['nextPageToken'];
    } while (nextPageToken != null);

    return products;
  }

  // ---------------- PRODUCTS: ADD ----------------

  static Future<String> addProduct({
    required String modelName,
    required String ram,
    required String storage,
    required String cashPrice,
  }) async {
    final url = Uri.parse('$_baseUrl/products');

    final response = await http.post(
      url,
      headers: _headers,
      body: jsonEncode({
        'fields': _encodeFields({
          'modelName': modelName,
          'ram': ram,
          'storage': storage,
          'cashPrice': cashPrice,
        }),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Product save failed: ${response.body}');
    }

    final data = jsonDecode(response.body);
    return data['name'].toString().split('/').last;
  }

  // ---------------- PRODUCTS: UPDATE ----------------

  static Future<void> updateProduct({
    required String id,
    required String modelName,
    required String ram,
    required String storage,
    required String cashPrice,
  }) async {
    final fields = {
      'modelName': modelName,
      'ram': ram,
      'storage': storage,
      'cashPrice': cashPrice,
    };

    final url = Uri.parse(
      '$_baseUrl/products/$id',
    ).replace(
      queryParameters: {
        'updateMask.fieldPaths': fields.keys.toList(),
      },
    );

    final response = await http.patch(
      url,
      headers: _headers,
      body: jsonEncode({
        'fields': _encodeFields(fields),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Product update failed: ${response.body}');
    }
  }

  // ---------------- PRODUCTS: DELETE ----------------

  static Future<void> deleteProduct(String id) async {
    final url = Uri.parse('$_baseUrl/products/$id');

    final response = await http.delete(
      url,
      headers: _headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 204) {
      throw Exception('Product delete failed: ${response.body}');
    }
  }

  // ---------------- CUSTOMER PHOTO PATHS ----------------

  static Future<void> saveCustomerPhotoPaths({
    required String customerId,
    String? customerPhotoPath,
    String? nidPhotoPath,
  }) async {
    final key = 'customerPhotoPaths';
    final oldData = await storage.read(key: key);

    Map<String, dynamic> allPaths = {};

    if (oldData != null) {
      try {
        allPaths = jsonDecode(oldData);
      } catch (_) {
        allPaths = {};
      }
    }

    allPaths[customerId] = {
      'customerPhoto': customerPhotoPath,
      'nidPhoto': nidPhotoPath,
    };

    await storage.write(
      key: key,
      value: jsonEncode(allPaths),
    );
  }

  static Future<Map<String, String?>> getCustomerPhotoPaths(
    String customerId,
  ) async {
    final data = await storage.read(
      key: 'customerPhotoPaths',
    );

    if (data == null) {
      return {
        'customerPhoto': null,
        'nidPhoto': null,
      };
    }

    try {
      final allPaths = jsonDecode(data);
      final paths = allPaths[customerId] ?? {};

      return {
        'customerPhoto': paths['customerPhoto']?.toString(),
        'nidPhoto': paths['nidPhoto']?.toString(),
      };
    } catch (_) {
      return {
        'customerPhoto': null,
        'nidPhoto': null,
      };
    }
  }
}

