/// Matches the backend CategoryDTO from GET /categories/get-active-categories.
class CategoryModel {
  CategoryModel({required this.id, required this.name, required this.code});

  final String id;
  final String name;
  final String code;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      code: json['code'] as String? ?? '',
    );
  }
}