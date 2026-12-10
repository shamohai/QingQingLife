import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/presentation/paging/paging_list_view.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_error.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../../data/models/scan_log_item.dart';
import '../providers/scan_log_provider.dart';

/// 扫码记录页（/member/scan-record）
///
/// 结构（设计稿）：
///   系统风格返回栏「那些年我们喝过的酒」+ 近一年汇总文案（蓝色天空背景）
///   → 白色圆角内容区：扫码卡片列表 / 空状态
/// 数据来自 POST /api/promotion/getscanloglist，支持分页与下拉刷新。
class ScanRecordPage extends ConsumerWidget {
  static const String _backgroundAsset = 'assets/images/member/scan_record_bg.png';
  static const String _emptyAsset = 'assets/images/member/scan_record_empty.png';
  static const double _panelRadius = 20;

  const ScanRecordPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(scanLogSummaryProvider);
    // 背景图不延伸进 iPhone Duo 右侧竖栏
    final rightInset = RightBarInsetPadding.insetOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: rightInset,
              child: Image.asset(_backgroundAsset, width: double.infinity, fit: BoxFit.fitWidth),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  AppPageHeader(
                    title: '那些年我们喝过的酒',
                    centerTitle: true,
                    onBack: () => context.pop(),
                    iconColor: Colors.white,
                    titleStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white),
                  ),
                  _buildSummary(summary),
                  Expanded(child: _buildPanel(context, ref)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 顶部汇总文案，数字由接口 citycount / totalcount 提供。
  Widget _buildSummary(ScanLogSummary summary) {
    const labelStyle = TextStyle(fontSize: 13, color: Color(0xE6FFFFFF));
    const numberStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white);

    return Padding(
      // 底部留白让白色面板压住背景图下沿，形成设计稿的圆角衔接
      padding: const EdgeInsets.only(top: 24, bottom: 56),
      child: Center(
        child: RichText(
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          text: TextSpan(
            style: labelStyle,
            children: [
              const TextSpan(text: '一年内您在天佑德青稞酒在'),
              TextSpan(text: '${summary.cityCount}', style: numberStyle),
              const TextSpan(text: '个城市有约'),
              TextSpan(text: '${summary.totalCount}', style: numberStyle),
              const TextSpan(text: '次'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(BuildContext context, WidgetRef ref) {
    // SafeArea 只放开顶部让背景铺满，列表底部需自行让开系统导航 / Home Indicator
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(_panelRadius)),
      child: ColoredBox(
        color: const Color(0xFFF7F9FC),
        child: PagingListView<ScanLogItem>(
          provider: scanLogListProvider,
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomInset),
          separatorBuilder: const SizedBox(height: 12),
          loadingWidget: const Center(child: AppLoading()),
          errorWidget: AppError(onRetry: () => ref.read(scanLogListProvider.notifier).refresh()),
          emptyWidget: _buildEmptyState(ref),
          // 设计稿未展示「没有更多数据」提示，仅保留一点底部留白
          noMoreWidget: const SizedBox(height: 8),
          itemBuilder: (_, item, __) => ScanLogCard(item: item),
        ),
      ),
    );
  }

  Widget _buildEmptyState(WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async => ref.read(scanLogListProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        children: const [
          SizedBox(height: 64),
          Center(
            child: Image(image: AssetImage(_emptyAsset), width: 185, height: 185, fit: BoxFit.contain),
          ),
          SizedBox(height: 24),
          Text(
            '尊敬的用户您好,近一年内未扫产品的营销码',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF333333)),
          ),
          SizedBox(height: 8),
          Text(
            '通过扫产品的营销码,即可留下您与天佑德的记忆!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF999999)),
          ),
        ],
      ),
    );
  }
}

/// 扫码记录卡片：商品名 + 扫码时间，右侧城市。
class ScanLogCard extends StatelessWidget {
  final ScanLogItem item;

  const ScanLogCard({required this.item, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF222222)),
                ),
                const SizedBox(height: 8),
                Text(AppDateFormat.dateTimeSeconds(item.scanDate), style: const TextStyle(fontSize: 12, color: Color(0xFF999999))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on, size: 14, color: AppColors.serviceProjectBlue),
              const SizedBox(width: 2),
              Text(
                item.displayLocation,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.serviceProjectBlue),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
