import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/providers.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../member/data/models/welfare_list_model.dart';

/// 上次拉取福利列表的时间（接口字段 lastfetchdate）在本地存储中的 key。
const String welfareLastFetchDateStorageKey = 'welfare_last_fetch_date';

/// 待首页展示的福利弹窗数据。
///
/// 接口由首页接口被动触发，结果先写入这里，由首页在“当前确实停留在首页”时消费并弹窗，
/// 避免慢接口返回时用户已切到其他 Tab 或二级页面导致弹窗出现在非首页。
final homeWelfarePopupProvider = NotifierProvider<HomeWelfarePopupNotifier, List<WelfareItem>>(HomeWelfarePopupNotifier.new);

class HomeWelfarePopupNotifier extends Notifier<List<WelfareItem>> {
  @override
  List<WelfareItem> build() => const <WelfareItem>[];

  void publish(List<WelfareItem> welfareList) {
    if (welfareList.isEmpty) return;
    state = welfareList;
  }

  /// 取出待展示列表并清空，保证同一批福利只弹一次。
  List<WelfareItem> takePending() {
    final pending = state;
    if (pending.isNotEmpty) state = const <WelfareItem>[];
    return pending;
  }
}

/// 首页福利检查服务
class HomeWelfareService {
  final Ref ref;
  bool _isChecking = false;

  HomeWelfareService(this.ref);

  /// 首页接口（gethomeinfo）发起请求时被动触发。
  ///
  /// 不等待接口返回、不展示 loading，避免查询较慢的福利接口阻塞首页展示与操作。
  Future<void> checkOnHomeInfoRequested() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      await _fetchAndPublish();
    } catch (_) {
      // 后台静默检查失败不打扰首页正常交互
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _fetchAndPublish() async {
    // 冷启动时首页接口可能早于会话恢复完成，这里等待恢复后再判断登录态
    await ref.read(sessionProvider.notifier).ensureInitialized();
    if (ref.read(sessionProvider) != SessionState.authenticated) return;

    final localStorage = ref.read(localStorageProvider);
    final memberRepository = ref.read(memberRepositoryProvider);

    // 首次没有本地记录时传 null，由接口按全量处理
    final lastFetchDate = await localStorage.getString(welfareLastFetchDateStorageKey);
    final response = await memberRepository.getWelfareList(status: 1, lastFetchDate: lastFetchDate);

    // 请求期间可能已退出登录，此时不能再写入账号维度的拉取时间或弹窗
    if (ref.read(sessionProvider) != SessionState.authenticated) return;
    if (!response.success || response.data == null) return;

    final result = response.data!;
    // 无数据时接口返回 datatag 为空串，保留本地已有记录
    if (result.dataTag != null && result.dataTag!.isNotEmpty) {
      await localStorage.putString(welfareLastFetchDateStorageKey, result.dataTag!);
    }
    if (result.welfareList.isNotEmpty) {
      ref.read(homeWelfarePopupProvider.notifier).publish(result.welfareList);
    }
  }
}

final homeWelfareServiceProvider = Provider<HomeWelfareService>((ref) {
  return HomeWelfareService(ref);
});
