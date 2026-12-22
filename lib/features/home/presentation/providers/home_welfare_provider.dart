import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/providers.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../member/data/models/welfare_list_model.dart';

/// 上次拉取福利列表的时间（接口字段 lastfetchdate）在本地存储中的 key。
const String welfareLastFetchDateStorageKey = 'welfare_last_fetch_date';

// TODO(remove-temp-mock): 测试用临时假数据（2 条积分 + 2 条卡券），仅 Chrome Web 调试生效，测通后删除本段及引用。
List<WelfareItem>? _tempMockWelfareList() {
  if (!kDebugMode || !kIsWeb) return null;
  return <WelfareItem>[
    WelfareItem(welfareType: 2, welfareId: 1001, welfareName: '会员专属积分', count: 100, money: Decimal.zero),
    WelfareItem(welfareType: 2, welfareId: 1002, welfareName: '签到积分奖励', count: 20, money: Decimal.zero),
    WelfareItem(
      welfareType: 3,
      welfareId: 1003,
      welfareName: '80元优惠券',
      count: 3,
      money: Decimal.fromInt(80),
      startTime: DateTime(2026, 12, 1),
      endTime: DateTime(2026, 12, 31, 23, 59, 59),
    ),
    WelfareItem(
      welfareType: 1,
      welfareId: 1004,
      welfareName: '满199减20优惠券',
      count: 2,
      money: Decimal.fromInt(20),
      startTime: DateTime(2026, 12, 1),
      endTime: DateTime(2026, 12, 31, 23, 59, 59),
    ),
  ];
}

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

    // TODO(remove-temp-mock): 测试期间每次都直接展示模拟数据，测通后删除本段。
    final mockWelfareList = _tempMockWelfareList();
    if (mockWelfareList != null) {
      ref.read(homeWelfarePopupProvider.notifier).publish(mockWelfareList);
      return;
    }

    final localStorage = ref.read(localStorageProvider);
    final memberRepository = ref.read(memberRepositoryProvider);

    // 首次没有本地记录时传 null，由接口按全量处理
    final lastFetchDate = await localStorage.getString(welfareLastFetchDateStorageKey);
    // 记录本次拉取时间：下次请求作为 lastfetchdate 回传，避免每次全量查询
    final fetchTime = DateTime.now();
    final response = await memberRepository.getWelfareList(status: 1, lastFetchDate: lastFetchDate);

    // 请求期间可能已退出登录，此时不能再写入账号维度的拉取时间或弹窗
    if (ref.read(sessionProvider) != SessionState.authenticated) return;
    if (!response.success || response.data == null) return;

    final result = response.data!;
    // 无论本次是否返回福利数据都要保存拉取时间；web 端由 LocalStorage(SharedPreferences) 持久化到浏览器 localStorage
    await localStorage.putString(welfareLastFetchDateStorageKey, AppDateFormat.dateTimeSeconds(fetchTime));
    if (result.welfareList.isNotEmpty) {
      ref.read(homeWelfarePopupProvider.notifier).publish(result.welfareList);
    }
  }
}

final homeWelfareServiceProvider = Provider<HomeWelfareService>((ref) {
  return HomeWelfareService(ref);
});
