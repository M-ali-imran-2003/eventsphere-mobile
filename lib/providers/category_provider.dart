import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category_model.dart';
import '../services/category_service.dart';
import 'core_providers.dart';

final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService(apiClient: ref.watch(apiClientProvider));
});

final activeCategoriesProvider = FutureProvider.autoDispose<List<CategoryModel>>((ref) {
  return ref.watch(categoryServiceProvider).getActiveCategories();
});