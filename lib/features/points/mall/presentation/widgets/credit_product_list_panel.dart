import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../../app/router/route_names.dart';
import '../../../../../app/theme/app_breakpoints.dart';
import '../../../../../core/presentation/paging/paging_controller_mixin.dart';
import '../../../../../core/presentation/paging/paging_list_view.dart';
import '../../../../../core/providers/session_provider.dart';
import '../../../../../core/widgets/app_empty.dart';
import '../../data/models/get_credit_product_list_model.dart';
import '../providers/credit_product_list_provider.dart';
import 'points_category_sidebar.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../app/theme/app_colors.dart';

/// 积分商城商品列表面板
///
/// 左侧：积分段侧边栏（可点击切换）
/// 右侧：分页商品列表（PagingListView）
const double _kDuoColumnGap = 10;

class CreditProductListPanel extends ConsumerStatefulWidget {
  final int activeCategoryId;

  /// 是否以嵌入模式使用（PagingListView shrinkWrap + 不滚动）。
  /// 积分商城主页（NestedScrollView body）传 false：右侧列表独立滚动、侧边栏与分类条一起固定。
  final bool shrinkWrap;

  /// 点击左侧积分段后的回调（供外层重置滚动位置）
  final ValueChanged<int>? onRangeTap;

  const CreditProductListPanel({super.key, this.activeCategoryId = 0, this.shrinkWrap = true, this.onRangeTap});

  @override
  ConsumerState<CreditProductListPanel> createState() => _CreditProductListPanelState();
}

class _CreditProductListPanelState extends ConsumerState<CreditProductListPanel> {
  int _activeIndex = 0;
  ProviderSubscription<PagingData<CreditProductItem>>? _listKeepAlive;

  @override
  void initState() {
    super.initState();
    // 未登录且停留在「我能兑换」时，右侧展示登录引导而不构建 PagingListView，
    // 此时没有任何 Widget 监听 creditProductListProvider。autoDispose 的 Provider
    // 在没有监听者时会被立即回收：首次点击积分段时 setFilter() 发出的请求结果被丢弃，
    // 重建出来的 Notifier 又丢失了 _activeRangeLabel 而退化为「我能兑换」，
    // 未登录下返回空列表，于是误显示“暂无商品”（再次点击才正常）。
    // 这里用 listenManual 建立常驻订阅（不触发 rebuild），保证页面存活期间 Notifier 不被回收。
    _listKeepAlive = ref.listenManual<PagingData<CreditProductItem>>(creditProductListProvider, (_, _) {});
    ref.read(creditProductListProvider.notifier).ensureRangeLabel(kPointsRangeLabels[_activeIndex]);
  }

  @override
  void dispose() {
    _listKeepAlive?.close();
    super.dispose();
  }

  void _onRangeTap(int index) {
    setState(() => _activeIndex = index);
    ref.read(creditProductListProvider.notifier).setFilter(rangeLabel: kPointsRangeLabels[index], categoryId: widget.activeCategoryId);
    widget.onRangeTap?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    // 注意：shrinkWrap=true 时此 Widget 嵌套在外层可滚动视图内（PagingListView shrinkWrap + NeverScrollable）。
    // IntrinsicHeight 与 ListView/ShrinkWrappingViewport 不兼容，会触发 assertion 崩溃，
    // 原因是 ListView 的 ShrinkWrappingViewport 不支持计算 intrinsic 尺寸。
    //
    // 解决方案：移除 IntrinsicHeight，用 Stack 模拟"侧边栏背景延伸"效果：
    // - Stack 底层放一个覆盖整个区域的侧边栏背景色 Container（宽度 120px）
    // - 上层叠放真实的 Row（侧边栏 + 商品列表）
    // - 右侧白色 Container 覆盖掉右侧部分的灰色背景，左侧灰色背景自然延伸到底部
    // shrinkWrap=false（积分商城主页）时 Row 高度撑满 body，侧边栏随分类横条吸顶保持固定，只滚动右侧商品列表。
    // iPhone Duo 展开态与阔直板手机（如 Mate X8 展开，宽高比接近 1:1）显示右侧 2 列；
    // 普通狭长手机与折叠态保持单列横向卡片。列数需同时考虑阔直板，否则宽屏阔直板会退化成单列
    final isLoggedIn = ref.watch(sessionProvider) == SessionState.authenticated;
    final isDuoExpanded = TwoPane.fits(context);
    final showLoginPrompt = !isLoggedIn && _activeIndex == 0;
    final scrollController = widget.shrinkWrap ? null : PrimaryScrollController.maybeOf(context);

    return Stack(
      children: [
        // 底层：侧边栏背景色延伸层，覆盖整个高度（由右侧商品列表撑开）
        Positioned(left: 0, top: 0, bottom: 0, width: 120, child: ColoredBox(color: AppColors.servicePageBackground)),
        // 上层：真实内容 Row
        Row(
          crossAxisAlignment: widget.shrinkWrap ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
          children: [
            // 左侧积分段侧边栏
            PointsCategorySidebar(activeIndex: _activeIndex, onCategoryTap: _onRangeTap),
            // 右侧分页商品列表
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 270),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: showLoginPrompt
                      ? Center(
                          heightFactor: 1.0,
                          child: SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/images/service/icon_empty.png',
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
                                  ),
                                  //const SizedBox(height: 4),
                                  const Text(
                                    '没有可兑换商品',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF1D1D1F)),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text('当前积分 0', style: TextStyle(fontSize: 11, color: Color(0xFF8E8E93))),
                                  const SizedBox(height: 6),
                                  ElevatedButton(
                                    onPressed: () => context.push(RouteNames.login),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                                      shape: const StadiumBorder(),
                                      minimumSize: const Size(80, 30),
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      '登录',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            // 双列时每格与单列卡片同样式（左图右文）：按单元格宽度换算高宽比，避免格子过高
                            final isExpanded = TwoPane.fits(context);
                            final isWideSlab = context.isWideSlabPhone;
                            final cardSize = isExpanded ? 130.0 : (isWideSlab ? 112.0 : 95.0);
                            const rowGap = 10.0;
                            final cellWidth = (constraints.maxWidth - _kDuoColumnGap) / 2;
                            return PagingListView<CreditProductItem>(
                              provider: creditProductListProvider,
                              controller: scrollController,
                              shrinkWrap: widget.shrinkWrap,
                              physics: widget.shrinkWrap ? const NeverScrollableScrollPhysics() : null,
                              enablePullToRefresh: false,
                              emptyWidget: const AppEmpty(message: '暂无商品'),
                              // iPhone Duo 展开态与阔直板手机均显示 2 列；普通狭长手机保持单列
                              columns: (isDuoExpanded || isWideSlab) ? 2 : 1,
                              gridAspectRatio: cellWidth / (cardSize + rowGap),
                              itemBuilder: (context, item, index) => _buildProductCard(context, item, cardSize),
                              separatorBuilder: const SizedBox(height: rowGap),
                            );
                          },
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, CreditProductItem item, double cardSize) {
    final isService = item.isService;
    return GestureDetector(
      onTap: () =>
          GoRouter.of(context).push((isService ? RouteNames.serviceProductDetail : RouteNames.productDetail).replaceFirst(':id', item.productId.toString())),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          //boxShadow: [const BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 1))],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 商品图片
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AppNetworkImage(url: item.imgUrl, width: cardSize, height: cardSize, fit: BoxFit.cover),
            ),
            const SizedBox(width: 12),
            // 商品信息
            Expanded(
              child: Container(
                height: cardSize,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 名称 + 服务标签
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.productName,
                            style: const TextStyle(fontSize: 12, color: Color(0xFF1D1D1F), fontWeight: FontWeight.w500, height: 1.3),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // if (isService)
                        //   Container(
                        //     margin: const EdgeInsets.only(left: 4),
                        //     padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        //     decoration: BoxDecoration(color: const Color(0x1AFF2105), borderRadius: BorderRadius.circular(4)),
                        //     child: const Text(
                        //       '服务',
                        //       style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.serviceButtonRed),
                        //     ),
                        //   ),
                      ],
                    ),
                    // 积分 + 市场价 + 按钮
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // 第一行：积分价（宽度不足时等比缩小，避免横向溢出）
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${item.creditPrice}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.serviceButtonRed),
                                    ),
                                    const Text(
                                      ' 积分',
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.serviceButtonRed),
                                    ),
                                  ],
                                ),
                              ),
                              // 第二行：市场价（划线原价），与首页热门兑换卡片保持一致
                              if (item.marketPrice > 0)
                                Text(
                                  '¥${item.marketPrice.toStringAsFixed(2)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: Color(0xFF8E8E93),
                                    decoration: TextDecoration.lineThrough,
                                    // 删除线单独加深、加粗，保证在暗色主题下清晰可见
                                    decorationColor: Color(0xFF3A3A3C),
                                    decorationThickness: 2,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (isService)
                          OutlinedButton(
                            onPressed: () => GoRouter.of(context).push(RouteNames.serviceProductDetail.replaceFirst(':id', item.productId.toString())),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.serviceButtonRed, width: 1),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              shape: const StadiumBorder(),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              '查看',
                              style: TextStyle(fontSize: 10, color: AppColors.serviceButtonRed, fontWeight: FontWeight.w500),
                            ),
                          )
                        else
                          OutlinedButton(
                            onPressed: () => GoRouter.of(context).push(RouteNames.productDetail.replaceFirst(':id', item.productId.toString())),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.serviceButtonRed, width: 1),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              shape: const StadiumBorder(),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              '兑换',
                              style: TextStyle(fontSize: 10, color: AppColors.serviceButtonRed, fontWeight: FontWeight.w500),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
