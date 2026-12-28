import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_error.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/network/exceptions/exceptions.dart';
import '../../domain/models/reservation_service_detail_model.dart';
import '../providers/reservation_service_detail_provider.dart';
import '../widgets/project_detail_hero_image.dart';
import '../widgets/reservation_service_detail_info_card.dart';
import '../widgets/reservation_service_detail_bottom_bar.dart';

/// 预约服务详情页面（服务预约 tab - 真实 API 数据）
///
/// 路由: /service/reservation/:id
/// 进入方式: 从服务中心 - 服务预约 tab 列表页跳转
class ReservationServiceDetailPage extends ConsumerWidget {
  final String serviceId;

  const ReservationServiceDetailPage({super.key, required this.serviceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = int.tryParse(serviceId) ?? 0;
    final detailAsync = ref.watch(reservationServiceDetailProvider(id));

    return Scaffold(
      backgroundColor: AppColors.servicePageBackground,
      appBar: detailAsync.when(
        loading: () => _buildAppBar(context),
        error: (_, _) => _buildAppBar(context),
        data: (detail) => _buildAppBar(context, detail: detail),
      ),
      body: detailAsync.when(
        loading: () => const Center(child: AppLoading()),
        error: (error, stack) {
          String errorMessage = '加载失败，请稍后重试';
          if (error is ApiException) {
            errorMessage = error.toDisplayMessage(fallback: '加载失败，请稍后重试');
          }
          return Center(child: AppError(message: errorMessage));
        },
        data: (detail) => _buildBody(detail),
      ),
      bottomNavigationBar: detailAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => const SizedBox.shrink(),
        data: (detail) => ReservationServiceDetailBottomBar(detail: detail),
      ),
    );
  }

  Widget _buildBody(ReservationServiceDetail detail) {
    return SafeArea(
      top: false,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  ProjectDetailHeroImage(
                    heroAsset: detail.headImgUrl,
                    imageUrls: detail.bannerImages,
                    horizontalPadding: AppSpacing.compactPageMargin,
                    aspectRatio: 412 / 180,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: ReservationServiceDetailInfoCard(detail: detail),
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

  PreferredSizeWidget _buildAppBar(BuildContext context, {ReservationServiceDetail? detail}) {
    return AppBar(
      backgroundColor: AppColors.servicePageBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      // 竖栏模式下返回由竖栏操作列（WindowRailButtons）提供，顶部栏只保留标题
      automaticallyImplyLeading: false,
      leading: SideToolbar.show(context)
          ? null
          : IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 22),
              onPressed: () => context.pop(),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
      title: Text(detail?.serviceName ?? '预约项目详情', style: AppTextStyles.headlineSmall.copyWith(fontSize: 18, color: Colors.black)),
      centerTitle: false,
    );
  }
}
