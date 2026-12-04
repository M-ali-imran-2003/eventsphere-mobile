/// Only what the app needs from the backend LandingPage entity.
/// The design itself (themeConfigJson) is edited on the web panel.
class LandingPageModel {
  LandingPageModel({this.slug});

  final String? slug;

  factory LandingPageModel.fromJson(Map<String, dynamic> json) {
    return LandingPageModel(slug: json['slug'] as String?);
  }
}