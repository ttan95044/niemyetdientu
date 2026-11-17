import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:niemyetdientu/model/procedure_detail_response.dart';
import 'package:niemyetdientu/model/procedure_model.dart';
import 'package:niemyetdientu/service/base.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProcedureService {
  /// 🌐 Base API
  static const String _baseUrl = BaseService.apiUrl;

  static const Map<String, String> _headers = {
    'X-API-KEY': BaseService.apiKey,
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  static Future<int> _getCompanyId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('company_id') ?? 8;
  }

  /// 🧠 Lấy danh sách **thủ tục con** theo field_code
  static Future<List<ProcedureModel>> fetchProceduresByFieldCode(
    String fieldCode,
  ) async {
    try {
      final companyId = await _getCompanyId();
      final url = Uri.parse(
        '$_baseUrl/procedures/$fieldCode',
      ).replace(queryParameters: {'company_id': '$companyId'});

      final response = await http.get(url, headers: _headers);
      print('API URL: $url');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((e) => ProcedureModel.fromJson(e)).toList();
      } else {
        throw Exception('Lỗi tải danh sách thủ tục (${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Lỗi kết nối API procedures/$fieldCode: $e');
    }
  }

  /// 📄 Lấy chi tiết một thủ tục theo code
  static Future<ProcedureDetailResponse?> fetchProcedureDetail(
    String code,
  ) async {
    try {
      final companyId = await _getCompanyId();
      final url = Uri.parse(
        '$_baseUrl/procedure/$code',
      ).replace(queryParameters: {'company_id': '$companyId'});
      final response = await http.get(url, headers: _headers);
      print('API URL: $url');
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        return ProcedureDetailResponse.fromJson(data);
      } else {
        throw Exception('Lỗi tải chi tiết thủ tục (${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Lỗi kết nối API procedure/$code: $e');
    }
  }
}
