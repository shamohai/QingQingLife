import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/auth_redirect.dart';
import '../../../../app/theme/app_breakpoints.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../core/widgets/duo_bar_inset.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../../domain/models/reservation_service_detail_model.dart';

/// 预约服务详情 — 底部固定操作栏（服务预约 tab 真实 API 数据）
///
/// 固定高度 80dp，白色背景，顶部阴影。
/// - myReservationInfo 为 null：显示「立即预约」渐变按钮，可点击跳转报名页
/// - myReservationInfo 不为 null：显示「已预约」灰色按钮，不可点击
class ReservationServiceDetailBottomBar extends ConsumerWidget {
  final ReservationServiceDetail detail;

  const ReservationServiceDetailBottomBar({super.key, required this.detail});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasReserved = detail.myReservationInfo != null;
    // Duo 竖栏模式下按钮与正文卡片左右对齐；普通手机保持 30 的设计留白。
    final double sidePadding = AppBreakpoints.hasRightSidebar(context) ? 0 : 30;

    // 让位壳必须包在带背景的 Container 外层：Scaffold 会给 bottomNavigationBar
    // 下发整屏宽的紧约束，Container 在内层时白色背景会铺进右侧竖栏。
    // 放在外层后，Container 与按钮一起止于竖栏左侧。
    // 内层 SafeArea 只处理底部，右侧 padding 已被 RightBarInsetPadding 移除，不会双让。
    return RightBarInsetPadding(
      child: DuoBarInset(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, -2))],
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Padding(
              padding: EdgeInsets.fromLTRB(sidePadding, 8, sidePadding, 8),
              child: SizedBox(
                height: 40,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: hasReserved ? null : () => _handleBookTap(context, ref),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.round),
                      gradient: hasReserved
                          ? null
                          : const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [AppColors.serviceCtaGradStart, AppColors.serviceTabActive],
                            ),
                      color: hasReserved ? AppColors.serviceButtonDisabled : null,
                    ),
                    child: Center(
                      child: Text(
                        hasReserved ? '已预约' : '立即预约',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: hasReserved ? AppColors.serviceButtonDisabledText : Colors.white,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleBookTap(BuildContext context, WidgetRef ref) async {
    // 检查登录状态
    final session = ref.read(sessionProvider.notifier);
    await session.ensureInitialized();
    final isLoggedIn = ref.read(sessionProvider) == SessionState.authenticated;

    if (!context.mounted) return;

    if (!isLoggedIn) {
      // 未登录：跳转登录页，登录后返回当前页面
      final returnTo = GoRouterState.of(context).uri.toString();
      GoRouter.of(context).push(loginLocationFor(returnTo));
      return;
    }

    // 已登录：跳转预约表单页
    if (!context.mounted) return;
    context.pushNamed(
      'serviceBookingForm',
      pathParameters: {'id': detail.serviceId.toString()},
      extra: detail, // 传递完整的 detail 对象
    );
  }
}
