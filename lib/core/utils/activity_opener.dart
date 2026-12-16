import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:qingqinglife/app/router/route_names.dart';

/// 线上活动打开器，统一处理活动 URL 导航（支持 activityType 动态注入）。
///
/// 登录校验由路由层受保护路由统一处理，定位门禁、token 与位置参数由
/// [ActivityWebViewPage] 统一获取，这里只负责校验 URL 并跳转。
abstract final class ActivityOpener {
  static Future<void> open({
    required BuildContext context,
    required String actionUrl,
    required String activityId, // e.g. 'drinkmapactivity', 'drinkrankactivity', etc.
  }) async {
    final path = actionUrl.trim();
    if (path.isEmpty) return;

    final baseUri = Uri.tryParse(path);
    if (baseUri == null || (baseUri.scheme != 'http' && baseUri.scheme != 'https') || baseUri.host.isEmpty) return;

    if (!context.mounted) return;

    final activityType = activityId.trim();

    final queryParams = <String, String>{'url': baseUri.toString(), if (activityType.isNotEmpty) 'activityType': activityType};
    final route = Uri(path: RouteNames.activityWebView, queryParameters: queryParams);
    context.push(route.toString());
  }
}
