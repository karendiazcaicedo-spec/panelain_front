import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/product.dart';

class InventoryService {
  final String _baseUrl = kIsWeb 
      ? "http://localhost:3001/api/inventario/inventario" 
      : "http://10.0.2.2:3001/api/inventario/inventario";

  // Obtenemos la lista de productos
  Future<List<Product>> getInventory(String token) async {
    try {
      final response = await http.get(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token', // Enviamos el token en las cabeceras
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final List<dynamic> productosJson = data['productos'];
        return productosJson.map((json) => Product.fromJson(json)).toList();
      } else {
        throw Exception('Error al cargar inventario: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Agregamos un nuevo producto
  Future<bool> addProduct(String token, Map<String, dynamic> productData) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(productData),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}
