import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../points/mall/data/models/get_recommend_product_list_model.dart';
import '../../../product/domain/repositories/product_repository.dart' as repo;
import '../widgets/home_hot_products.dart';

/// 首页静态数据 Provider（金刚区、热门兑换、每月权益、活动模块）
///
/// 轮播图由独立的 `homeCarouselProvider` 提供。
///
/// 每月权益等内容与账号相关：退出登录或会话失效时由
/// `userSessionCleanupProvider` 统一 invalidate，避免换账号后仍展示上一个账号的数据。
final homeStaticDataProvider = FutureProvider<HomeStaticData>((ref) async {
  final repository = ref.read(productRepositoryProvider);
  final response = await repository.getHomeProductData();
  if (!response.success || response.data == null) {
    throw Exception(response.message);
  }
  final data = response.data!;
  return HomeStaticData(
    kingKongItems: data.kingKongItems,
    newUserGifts: data.newUserGifts,
    monthlyBenefits: data.monthlyBenefits,
    hotProducts: data.hotProducts,
    recommendProducts: data.recommendProducts,
    exchangeRecords: data.exchangeRecords,
    hotSearchKeywords: data.hotSearchKeywords,
    topicActivities: data.topicActivities,
    activityBlocks: data.activityBlocks,
    topicActivityBlocks: data.topicActivityBlocks,
  );
});

/// 首页静态聚合数据
class HomeStaticData {
  final List<repo.HomeKingKongItem> kingKongItems;
  final List<repo.HomeNewUserGift> newUserGifts;
  final List<repo.HomeMonthlyBenefit> monthlyBenefits;
  final List<repo.ProductCard> hotProducts;
  final List<CreditMallProduct> recommendProducts;
  final List<ExchangeRecord> exchangeRecords;
  final List<String> hotSearchKeywords;
  final Map<String, String> topicActivities;
  final List<repo.HomeActivityBlock> activityBlocks;
  final List<repo.HomeTopicActivityBlock> topicActivityBlocks;

  const HomeStaticData({
    required this.kingKongItems,
    required this.newUserGifts,
    required this.monthlyBenefits,
    required this.hotProducts,
    this.recommendProducts = const <CreditMallProduct>[],
    this.exchangeRecords = const <ExchangeRecord>[],
    required this.hotSearchKeywords,
    required this.topicActivities,
    required this.activityBlocks,
    required this.topicActivityBlocks,
  });
}
