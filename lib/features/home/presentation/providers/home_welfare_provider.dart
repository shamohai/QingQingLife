import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/providers.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../../core/providers/session_provider.dart';
import '../widgets/welfare_popup_dialog.dart';

const String _kWelfareLastFetchDateKey = 'welfare_last_fetch_date';

/// 首页福利检查服务
class HomeWelfareService {
  final Ref ref;
  bool _isChecking = false;

  HomeWelfareService(this.ref);

  /// 异步被动检查福利列表（仅在已登录且停留在首页时展示弹窗）
  void checkWelfareOnHomeLoaded(BuildContext context) {
    // 1. 登录校验：未登录时不调接口
    final isAuthenticated = ref.read(sessionProvider) == SessionState.authenticated;
    if (!isAuthenticated || _isChecking) return;

    _isChecking = true;
    // 2. 完全解耦后台异步微任务触发，绝不阻塞首页 UI 渲染
    unawaited(_doCheckAndShowWelfare(context).whenComplete(() {
      _isChecking = false;
    }));
  }

  Future<void> _doCheckAndShowWelfare(BuildContext context) async {
    try {
      final localStorage = ref.read(localStorageProvider);
      final memberRepository = ref.read(memberRepositoryProvider);

      // 从本地读取上次拉取时间
      final lastFetchDate = await localStorage.getString(_kWelfareLastFetchDateKey);

      // 静默发起接口请求
      final response = await memberRepository.getWelfareList(
        status: 1,
        lastFetchDate: lastFetchDate,
      );

      if (!response.success || response.data == null) return;
      final result = response.data!;

      // 接口成功且返回 datatag 时写入持久化
      if (result.dataTag != null && result.dataTag!.isNotEmpty) {
        await localStorage.putString(_kWelfareLastFetchDateKey, result.dataTag!);
      }

      // 若福利列表非空且上下文有效，展示弹窗
      if (result.welfareList.isNotEmpty && context.mounted) {
        await showWelfarePopupDialog(context, result.welfareList);
      }
    } catch (_) {
      // 避免后台静默报错打扰应用正常交互
    }
  }
}

final homeWelfareServiceProvider = Provider<HomeWelfareService>((ref) {
  return HomeWelfareService(ref);
});
