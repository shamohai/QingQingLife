import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_response.dart';
import '../../../../../core/network/providers.dart';
import '../../domain/repositories/scan_log_repository.dart';
import '../models/scan_log_list_response.dart';

/// 扫码记录远程数据源（接口：POST /api/promotion/getscanloglist）
class ScanLogRemoteDataSource implements ScanLogRepository {
  final ApiClient apiClient;

  const ScanLogRemoteDataSource({required this.apiClient});

  @override
  Future<ApiResponse<ScanLogListResponse>> getScanLogList({required int pageIndex, required int pageSize}) {
    return apiClient.post<ScanLogListResponse>(
      '/api/promotion/getscanloglist',
      data: <String, dynamic>{'pageindex': pageIndex, 'pagesize': pageSize},
      fromJson: (dynamic json) => ScanLogListResponse.fromJson(json as Map<String, dynamic>? ?? const <String, dynamic>{}),
    );
  }
}

final scanLogRepositoryProvider = Provider<ScanLogRepository>((ref) {
  return ScanLogRemoteDataSource(apiClient: ref.read(apiClientProvider));
});
