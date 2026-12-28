import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/service_remote_datasource.dart';
import '../../../../core/network/exceptions/exceptions.dart';
import 'offline_activity_detail_provider.dart';
import 'offline_activity_record_provider.dart';
import 'service_provider.dart';

/// 线下活动报名提交（挚友会 / 活动报名共用）
///
/// 返回 void，成功时不抛异常；失败时抛 ApiException，调用方捕获处理。
final signupOfflineActivityProvider = FutureProvider.family.autoDispose<void, Map<String, dynamic>>((ref, params) async {
  final dataSource = ref.read(serviceRemoteDataSourceProvider);
  final response = await dataSource.signupOfflineActivity(
    activityId: params['activityid'] as String,
    username: params['username'] as String,
    phone: params['phone'] as String,
    idNo: params['idno'] as String? ?? '',
    remark: params['remark'] as String? ?? '',
    signupUserCount: params['signupusercount'] as int? ?? 1,
  );
  // 仅校验 success，不要求 data（报名接口成功时可能无数据载荷）
  if (!response.success) throw ApiException(code: response.code, message: response.message);
  // 报名成功后刷新相关缓存：报名记录、活动详情（已报名状态）、两个活动列表（issignup 标记）
  ref.invalidate(myOfflineActivityRecordProvider);
  ref.invalidate(offlineActivityDetailProvider(params['activityid'] as String));
  ref.invalidate(offlineActivityListProvider);
  ref.invalidate(zhiyouhuiActivityListProvider);
});
