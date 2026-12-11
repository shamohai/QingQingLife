import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 首页每月权益的领取状态（页面级，不随首页数据接口重新请求而丢失）。
///
/// 独立成文件的原因：领取（首页）、下单（积分确认页）、退出登录清理都需要读写它，
/// 放在页面文件里会导致其他功能反向依赖页面。

class _HomeStringSetNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void add(String id) {
    state = <String>{...state, id};
  }

  void remove(String id) {
    state = <String>{...state}..remove(id);
  }
}

class _HomeActiveUserServiceIdNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void set(int id) {
    state = id;
  }
}

/// 首页每月权益领取中 ID 集合 Provider
final homeClaimingIdsProvider = NotifierProvider.autoDispose<_HomeStringSetNotifier, Set<String>>(_HomeStringSetNotifier.new);

/// 首页当月激活的 userServiceId（>0 表示当月已成功领取）
final homeActiveUserServiceIdProvider = NotifierProvider.autoDispose<_HomeActiveUserServiceIdNotifier, int>(_HomeActiveUserServiceIdNotifier.new);
