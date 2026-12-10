import '../../../../core/network/api_response.dart';
import '../../data/models/scan_log_list_response.dart';

/// 扫码记录仓库接口
abstract class ScanLogRepository {
  /// 获取用户近一年扫码记录（POST /api/promotion/getscanloglist）。
  ///
  /// authtoken 与公共 meta 由网络拦截器统一注入，这里只传分页参数。
  Future<ApiResponse<ScanLogListResponse>> getScanLogList({required int pageIndex, required int pageSize});
}
