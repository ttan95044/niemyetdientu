import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:niemyetdientu/model/category_model.dart';
import 'package:niemyetdientu/service/base.dart';

class CategoryService {
  static Future<List<CategoryModel>> fetchCategories({
    int companyId = 1,
  }) async {
    final String apiUrl = "${BaseService.apiUrl}/fields?company_id=$companyId";

    final response = await http.get(
      Uri.parse(apiUrl),
      headers: {'X-API-KEY': BaseService.apiKey, 'Accept': 'application/json'},
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);

      return data.map((item) {
        final id = item['id'] as int;
        final model = CategoryModel.fromJson(item);

        return model.copyWith(color: _getColorById(id));
      }).toList();
    } else {
      throw Exception('Lỗi tải danh mục: ${response.statusCode}');
    }
  }

  static String _getColorById(int id) {
    if (id <= 0) return "0xFF9C27B0";

    const int baseColorInt = 0xFF9C27B0;

    final Color baseColor = Color(baseColorInt);
    final HSLColor baseHsl = HSLColor.fromColor(baseColor);

    const double goldenAngle = 137.5;

    final double hue = (baseHsl.hue + (id - 1) * goldenAngle) % 360;

    final HSLColor newHsl = baseHsl.withHue(hue);

    final Color newColor = newHsl.toColor();

    final String hex = newColor.value
        .toRadixString(16)
        .padLeft(8, '0')
        .toUpperCase();

    return '0x$hex';
  }
}
