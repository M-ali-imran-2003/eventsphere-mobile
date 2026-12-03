import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/category_model.dart';
import 'api_client.dart';

class CategoryService {
  CategoryService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  Future<List<CategoryModel>> getActiveCategories() async {
    final response = await _dio.get(ApiEndpoints.activeCategories);
    final data = response.data as List;
    return data
        .map((c) => CategoryModel.fromJson(c as Map<String, dynamic>))
        .toList();
  }
}