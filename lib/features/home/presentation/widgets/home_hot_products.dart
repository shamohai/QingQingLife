import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../points/mall/data/models/get_recommend_product_list_model.dart';
import 'home_credit_product_card.dart';

/// 热门兑换 - 兑换记录数据模型
class ExchangeRecord {
  final String userName;
  final String timeAgo;
  final String actionText;

  const ExchangeRecord({required this.userName, required this.timeAgo, required this.actionText});
}

/// 热门兑换标题下方单行上下滚动的兑换记录组件
class ExchangeRecordTicker extends StatefulWidget {
  final List<ExchangeRecord> records;
  final Duration autoPlayInterval;

  const ExchangeRecordTicker({super.key, this.records = const <ExchangeRecord>[], this.autoPlayInterval = const Duration(seconds: 3)});

  @override
  State<ExchangeRecordTicker> createState() => _ExchangeRecordTickerState();
}

class _ExchangeRecordTickerState extends State<ExchangeRecordTicker> {
  late PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;

  List<ExchangeRecord> get _records => widget.records;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _startAutoPlay();
  }

  @override
  void didUpdateWidget(ExchangeRecordTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.records != widget.records) {
      _currentPage = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      });
      _startAutoPlay();
    }
  }

  void _startAutoPlay() {
    _timer?.cancel();
    if (_records.length <= 1) return;
    _timer = Timer.periodic(widget.autoPlayInterval, (timer) {
      if (!mounted || !_pageController.hasClients) return;
      if (_pageController.position.isScrollingNotifier.value) return;
      _currentPage = (_currentPage + 1) % _records.length;
      if (_currentPage == 0) {
        _pageController.jumpToPage(0);
      } else {
        _pageController.animateToPage(_currentPage, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_records.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 38,
      padding: const EdgeInsets.only(left: 2, right: 10, top: 2, bottom: 2),
      decoration: BoxDecoration(color: const Color(0xFFF6F7F9), borderRadius: BorderRadius.circular(19)),
      child: Row(
        children: [
          Image.asset(
            'assets/images/home/laba.png',
            width: 32,
            height: 32,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(color: Color(0xFF2979FF), shape: BoxShape.circle),
              child: const Icon(Icons.campaign_rounded, size: 20, color: Colors.white),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _records.length,
              itemBuilder: (context, index) {
                final record = _records[index];
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Text(
                        record.userName,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF333333), fontWeight: FontWeight.w400),
                      ),
                      const SizedBox(width: 8),
                      Text(record.timeAgo, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          record.actionText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF333333)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 热门兑换横向滚动列表（白色卡片容器）
/// 数据源统一来自 POST /api/common/app/gethomeinfo 中的 recommendproducts 字段
class HomeHotProducts extends StatelessWidget {
  final List<CreditMallProduct> items;
  final List<ExchangeRecord>? exchangeRecords;

  const HomeHotProducts({super.key, required this.items, this.exchangeRecords});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final records = exchangeRecords ?? const <ExchangeRecord>[];

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 5, // 上下边距
        horizontal: 12, // 左右边距
      ),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(AppRadius.md))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/home/kingkong_member.png',
                    width: 24,
                    height: 24,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(color: Color(0xFFE53935), shape: BoxShape.circle),
                      child: const Icon(Icons.local_fire_department, size: 10, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text('热门兑换', style: AppTextStyles.headlineSmall),
                ],
              ),
            ],
          ),
          if (records.isNotEmpty) ...[const SizedBox(height: AppSpacing.xs), ExchangeRecordTicker(records: records)],
          const SizedBox(height: AppSpacing.md),
          HotProductsStrip(items: items),
        ],
      ),
    );
  }
}

/// 横向商品列表。
///
/// 使用 SingleChildScrollView(横向) + Row：高度由卡片真实布局决定，
/// 不写死高度，也不做运行时测量，因此字体缩放与不同平台下都不会溢出或留白。
/// 数据量每页约 10 条，一次性构建的开销可以接受。
class HotProductsStrip extends StatelessWidget {
  final List<CreditMallProduct> items;

  const HotProductsStrip({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            GestureDetector(
              onTap: () => context.push(RouteNames.serviceProductDetail.replaceFirst(':id', '${items[i].productId}')),
              child: HomeCreditProductCard(product: items[i]),
            ),
          ],
        ],
      ),
    );
  }
}
