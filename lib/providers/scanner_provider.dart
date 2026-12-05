import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/scanner_service.dart';
import 'core_providers.dart';

final scannerServiceProvider = Provider<ScannerService>((ref) {
  return ScannerService(apiClient: ref.watch(apiClientProvider));
});