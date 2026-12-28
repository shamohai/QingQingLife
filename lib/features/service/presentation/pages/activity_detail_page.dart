import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/router/route_names.dart';

import '../../../../app/router/auth_redirect.dart';
import '../../../../app/theme/app_breakpoints.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_error.dart';
import '../../../../core/widgets/duo_bar_inset.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/models/offline_activity_detail_model.dart';
import '../providers/offline_activity_detail_provider.dart';
import '../widgets/activity_detail_info_card.dart';
import '../widgets/project_detail_hero_image.dart';

/// 活动详情页面（活动报名 tab - 真实 API 数据）
///
/// 路由: /service/activity/:id
/// 进入方式: 从服务中心 - 活动报名 tab 列表页跳转
/// 数据源: getofflineactivitydetail 接口，activityid 由列表页传入
class ActivityDetailPage extends ConsumerWidget {
  final String activityId;

  const ActivityDetailPage({super.key, required this.activityId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(offlineActivityDetailProvider(activityId));

    return Scaffold(
      backgroundColor: AppColors.servicePageBackground,
      appBar: detailAsync.when(
        loading: () => _buildAppBar(context),
        error: (_, _) => _buildAppBar(context),
        data: (detail) => _buildAppBar(context, title: detail.title),
      ),
      body: detailAsync.when(
        loading: () => const Center(child: AppLoading()),
        error: (_, _) => Center(
          child: AppError(message: '加载失败，请稍后重试', onRetry: () => ref.invalidate(offlineActivityDetailProvider(activityId))),
        ),
        data: (detail) => _buildBody(detail),
      ),
      bottomNavigationBar: detailAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => const SizedBox.shrink(),
        data: (detail) => _buildBottomBar(context, ref, detail),
      ),
    );
  }

  Future<void> _onBookTap(BuildContext context, WidgetRef ref, OfflineActivityDetail detail) async {
    if (!detail.isSignup) return;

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

    // 已登录：跳转报名表单页
    if (!context.mounted) return;
    context.push(RouteNames.serviceActivityBookingForm.replaceFirst(':id', detail.activityId), extra: detail);
  }

  /// 底部固定操作栏：已报名时按钮置灰显示"已报名"，可点击时跳转报名表单
  Widget _buildBottomBar(BuildContext context, WidgetRef ref, OfflineActivityDetail detail) {
    // 让位壳必须包在带背景的 Container 外层：Scaffold 会给 bottomNavigationBar
    // 下发整屏宽的紧约束，Container 在内层时白色背景会铺进右侧竖栏。
    // Duo 竖栏模式下再按 Body 边距内缩，按钮与正文卡片左右对齐；
    // 普通手机保持通栏与 30 的设计留白。
    final bool duoBarMode = AppBreakpoints.hasRightSidebar(context);
    final double sidePadding = duoBarMode ? 0 : 30;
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
              padding: EdgeInsets.fromLTRB(sidePadding, 14, sidePadding, 14),
              child: SizedBox(
                height: 51,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: detail.isSignup ? () => _onBookTap(context, ref, detail) : null,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.round),
                      gradient: detail.isSignup
                          ? const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [AppColors.serviceCtaGradStart, AppColors.serviceTabActive],
                            )
                          : null,
                      color: detail.isSignup ? null : const Color(0xFFCCCCCC),
                    ),
                    child: Center(
                      child: Text(
                        detail.isSignup ? '立即报名' : detail.message,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.white, height: 1.5),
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

  Widget _buildBody(OfflineActivityDetail detail) {
    // 内容区与底栏使用同一套让位：右侧竖栏由 RightBarInsetPadding 统一处理
    return RightBarInsetPadding(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  ProjectDetailHeroImage(
                    heroAsset: detail.postUrl,
                    imageUrls: detail.bannerImages,
                    videoUrl: detail.videoUrl,
                    videoPoster: detail.videoPoster,
                    horizontalPadding: AppSpacing.compactPageMargin,
                    aspectRatio: 412 / 180,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: ActivityDetailInfoCard(detail: detail),
                  ),
                ],
              ),
            ),
          ),
          // 滚动到底时，卡片与底部操作栏之间保留间距，避免底部圆角被裁切
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, {String? title}) {
    return AppBar(
      backgroundColor: AppColors.servicePageBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: 52,
      // 竖栏模式下返回由竖栏操作列（WindowRailButtons）提供，顶部栏只保留标题
      automaticallyImplyLeading: false,
      leading: SideToolbar.show(context)
          ? null
          : IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 22),
              onPressed: () => Navigator.of(context).pop(),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
      title: Text('活动详情', style: AppTextStyles.headlineSmall.copyWith(fontSize: 18, color: Colors.black)),
      centerTitle: false,
    );
  }
}
