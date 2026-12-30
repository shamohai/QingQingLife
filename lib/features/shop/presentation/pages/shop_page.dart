import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_empty.dart';
import '../../../../core/widgets/app_error.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../domain/models/shop_catalog.dart';
import '../providers/shop_catalog_provider.dart';
import '../widgets/shop_product_item.dart';

/// 蓝湖设计稿「特色商城-青藏特色」UI 还原页。
///
/// 接口尚未提供：数据来自明确标记 Mock 的 [shopCatalogProvider]，
/// 接口就绪后仅替换 Provider 数据源即可，无需改动本页 Widget 结构。
class ShopPage extends ConsumerWidget {
  const ShopPage({super.key});

  static const double _designWidth = 440;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogAsync = ref.watch(shopCatalogProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(statusBarColor: Colors.white, statusBarIconBrightness: Brightness.dark, statusBarBrightness: Brightness.light),
      child: Scaffold(
        backgroundColor: AppColors.servicePageBackground,
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // 手机宽度下按设计稿等比缩小；展开态宽度变大时封顶为 1，避免字体和图片被放大
              final scale = math.min(constraints.maxWidth / _designWidth, 1.0);
              return Column(
                children: [
                  catalogAsync.when(
                    loading: () => const Expanded(child: AppLoading()),
                    error: (error, _) => Expanded(
                      child: AppError(message: '加载失败：$error', onRetry: () => ref.invalidate(shopCatalogProvider)),
                    ),
                    data: (catalog) => Expanded(
                      child: Column(
                        children: [
                          _ShopHeader(catalog: catalog, scale: scale),
                          SizedBox(height: 10 * scale),
                          Expanded(
                            child: _ShopBody(catalog: catalog, scale: scale),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 顶部白色搜索区 + 金刚区入口
class _ShopHeader extends ConsumerWidget {
  const _ShopHeader({required this.catalog, required this.scale});

  final ShopCatalog catalog;
  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedEntryId = ref.watch(shopSelectedEntryProvider);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(14 * scale)),
        boxShadow: [BoxShadow(color: const Color(0x1A000000), offset: Offset(0, 2 * scale), blurRadius: 4 * scale)],
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14 * scale, 18 * scale, 14 * scale, 0),
            child: SizedBox(
              height: 40 * scale,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.primary, width: 1),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 14 * scale),
                    Icon(Icons.search, size: 18 * scale, color: AppColors.primary),
                    SizedBox(width: 8 * scale),
                    Expanded(
                      child: TextField(
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        style: TextStyle(color: Colors.black, fontSize: 14 * scale),
                        decoration: InputDecoration(
                          hintText: '搜索心仪好物',
                          hintStyle: const TextStyle(color: Color(0xFF949599)),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => FocusScope.of(context).unfocus(),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16 * scale, vertical: 8 * scale),
                        child: Text(
                          '搜索',
                          style: TextStyle(color: AppColors.primary, fontSize: 14 * scale, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(23 * scale, 18 * scale, 21 * scale, 14 * scale),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final entry in catalog.entries)
                  _ShopEntryItem(
                    entry: entry,
                    selected: entry.id == selectedEntryId,
                    scale: scale,
                    onTap: () => ref.read(shopSelectedEntryProvider.notifier).select(entry.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopEntryItem extends StatelessWidget {
  const _ShopEntryItem({required this.entry, required this.selected, required this.scale, required this.onTap});

  final ShopEntry entry;
  final bool selected;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 80 * scale,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipOval(
              child: Image.asset(entry.iconAsset, width: 60 * scale, height: 60 * scale, fit: BoxFit.cover),
            ),
            SizedBox(height: 8 * scale),
            Text(
              entry.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: selected ? AppColors.primary : const Color(0xFF666666), fontSize: 16 * scale, height: 1),
            ),
          ],
        ),
      ),
    );
  }
}

/// 左侧分类栏 + 右侧 Banner / 商品列表
class _ShopBody extends ConsumerWidget {
  const _ShopBody({required this.catalog, required this.scale});

  final ShopCatalog catalog;
  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCategoryId = ref.watch(shopSelectedCategoryProvider);
    final section = catalog.sections[selectedCategoryId];
    final isExpanded = TwoPane.fits(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 135 * scale,
          child: Column(
            children: [
              for (var index = 0; index < catalog.categories.length; index++) ...[
                if (index > 0) SizedBox(height: 4 * scale),
                _ShopCategoryItem(
                  category: catalog.categories[index],
                  selected: catalog.categories[index].id == selectedCategoryId,
                  scale: scale,
                  onTap: () => ref.read(shopSelectedCategoryProvider.notifier).select(catalog.categories[index].id),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(14 * scale)),
            ),
            child: section == null
                ? const AppEmpty(message: '暂无商品')
                : Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 12 * scale, left: 10 * scale, right: 20 * scale),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10 * scale),
                          child: AspectRatio(
                            aspectRatio: 273 / 100,
                            child: Image.asset(section.bannerAsset, fit: BoxFit.cover),
                          ),
                        ),
                      ),
                      SizedBox(height: 12 * scale),
                      Expanded(
                        // 大屏（iPhone Duo 展开态）与积分商城一致显示 2 列；普通手机保持单列
                        child: GridView.builder(
                          padding: EdgeInsets.only(left: 10 * scale, right: 20 * scale, bottom: 16 * scale),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isExpanded ? 2 : 1,
                            crossAxisSpacing: 10 * scale,
                            mainAxisSpacing: 8 * scale,
                            mainAxisExtent: 112 * scale,
                          ),
                          itemCount: section.products.length,
                          itemBuilder: (context, index) => ShopProductItem(
                            product: section.products[index],
                            scale: scale,
                            onAddTap: () {
                              // TODO: 接口就绪后接入购物车加购逻辑
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('特色商城接口尚未提供，暂不支持加购'), duration: Duration(seconds: 2)));
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _ShopCategoryItem extends StatelessWidget {
  const _ShopCategoryItem({required this.category, required this.selected, required this.scale, required this.onTap});

  final ShopCategory category;
  final bool selected;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 130 * scale,
        height: 58 * scale,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.only(topRight: Radius.circular(14 * scale), bottomRight: Radius.circular(14 * scale)),
        ),
        child: Row(
          children: [
            SizedBox(width: 14 * scale),
            Container(width: 4 * scale, height: 20 * scale, color: selected ? AppColors.primary : Colors.transparent),
            Expanded(
              child: Center(
                child: Text(
                  category.name,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected ? AppColors.primary : Colors.black,
                    fontSize: 16 * scale,
                    fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                    height: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
