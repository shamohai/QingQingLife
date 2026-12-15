import '../../../../core/network/api_response.dart';
import '../../../home/data/models/carousel_model.dart';
import '../../../home/presentation/widgets/home_hot_products.dart';
import '../../../points/mall/data/models/get_recommend_product_list_model.dart';

/// 商品仓库接口
abstract class ProductRepository {
  /// 获取首页轮播图列表
  Future<ApiResponse<List<CarouselBanner>>> getCarouselList({required CarouselType type});

  /// 获取首页商品数据（轮播、金刚区、热卖等）
  Future<ApiResponse<HomeProductData>> getHomeProductData({bool forceUpdate = true});
}

/// 首页商品聚合数据
class HomeProductData {
  final List<HomeBanner> banners;
  final List<HomeKingKongItem> kingKongItems;
  final List<HomeNewUserGift> newUserGifts;
  final List<ProductCard> hotProducts;
  final List<CreditMallProduct> recommendProducts;
  final List<ExchangeRecord> exchangeRecords;
  final List<String> hotSearchKeywords;
  final Map<String, String> topicActivities;
  final List<HomeMonthlyBenefit> monthlyBenefits;
  final List<HomeActivityBlock> activityBlocks;
  final List<HomeTopicActivityBlock> topicActivityBlocks;

  const HomeProductData({
    required this.banners,
    required this.kingKongItems,
    required this.newUserGifts,
    required this.hotProducts,
    this.recommendProducts = const <CreditMallProduct>[],
    this.exchangeRecords = const <ExchangeRecord>[],
    required this.hotSearchKeywords,
    required this.topicActivities,
    required this.monthlyBenefits,
    required this.activityBlocks,
    required this.topicActivityBlocks,
  });
}

/// 首页轮播图
class HomeBanner {
  final String imageUrl;
  final String title;
  final String actionUrl;

  const HomeBanner({required this.imageUrl, required this.title, required this.actionUrl});
}

/// 首页金刚区项
class HomeKingKongItem {
  final String iconUrl;
  final String label;
  final String? actionUrl;
  final JumpType jumpType;

  const HomeKingKongItem({required this.iconUrl, required this.label, this.actionUrl, this.jumpType = JumpType.none});
}

/// 首页新人礼
class HomeNewUserGift {
  final String title;
  final String? desc;
  final String? imageUrl;
  final String? actionUrl;

  const HomeNewUserGift({required this.title, this.desc, this.imageUrl, this.actionUrl});
}

/// 每月权益
class HomeMonthlyBenefit {
  final String id;
  final String title;
  final String? imageUrl;
  final String? actionUrl;
  final int userServiceId;
  final bool isReceived; // 当月权益优惠券已领取
  final bool settlemented; // 已发货\已兑换\已核销
  final int serviceId;
  final int settlmentedPid; // 本月已核销的产品id

  const HomeMonthlyBenefit({
    required this.id,
    required this.title,
    this.imageUrl,
    this.actionUrl,
    this.userServiceId = 0,
    this.isReceived = false,
    this.settlemented = false,
    this.serviceId = 0,
    this.settlmentedPid = 0,
  });

  bool get isClaimed => userServiceId > 0 || isReceived;

  HomeMonthlyBenefit copyWith({
    String? id,
    String? title,
    String? imageUrl,
    String? actionUrl,
    int? userServiceId,
    bool? isReceived,
    bool? settlemented,
    int? serviceId,
    int? settlmentedPid,
  }) {
    return HomeMonthlyBenefit(
      id: id ?? this.id,
      title: title ?? this.title,
      imageUrl: imageUrl ?? this.imageUrl,
      actionUrl: actionUrl ?? this.actionUrl,
      userServiceId: userServiceId ?? this.userServiceId,
      isReceived: isReceived ?? this.isReceived,
      settlemented: settlemented ?? this.settlemented,
      serviceId: serviceId ?? this.serviceId,
      settlmentedPid: settlmentedPid ?? this.settlmentedPid,
    );
  }
}

/// 首页线上活动卡片
class HomeActivityBlock {
  final String id;
  final String? imageUrl;
  final List<String>? imageUrls;
  final String title;
  final String? actionUrl;

  const HomeActivityBlock({required this.id, this.imageUrl, this.imageUrls, required this.title, this.actionUrl});
}

/// 商品专题活动块（含商品卡片）
class HomeTopicActivityBlock {
  final String id;
  final String? imageUrl;
  final String title;
  final String? actionUrl;
  final ProductCard? product;
  final bool isSignup;

  const HomeTopicActivityBlock({
    required this.id,
    this.imageUrl,
    required this.title,
    this.actionUrl,
    this.product,
    this.isSignup = true,
  });
}

/// 商品卡片（列表展示用）
class ProductCard {
  final String id;
  final String imageUrl;
  final String name;
  final int priceCents;
  final int? originalPriceCents;
  final String? tag;
  final int? salesCount;

  const ProductCard({
    required this.id,
    required this.imageUrl,
    required this.name,
    required this.priceCents,
    this.originalPriceCents,
    this.tag,
    this.salesCount,
  });
}

/// 商品详情
class ProductDetail {
  final String id;
  final String name;
  final String description;
  final List<String> images;
  final int priceCents;
  final int? originalPriceCents;
  final List<ProductSku> skus;
  final List<ProductSpec> specs;
  final String? brand;
  final String? origin;

  const ProductDetail({
    required this.id,
    required this.name,
    required this.description,
    required this.images,
    required this.priceCents,
    this.originalPriceCents,
    required this.skus,
    required this.specs,
    this.brand,
    this.origin,
  });
}

/// 商品 SKU
class ProductSku {
  final String id;
  final String name;
  final int priceCents;
  final int stock;
  final Map<String, String> attributes;

  const ProductSku({required this.id, required this.name, required this.priceCents, required this.stock, required this.attributes});
}

/// 商品规格参数
class ProductSpec {
  final String key;
  final String value;

  const ProductSpec({required this.key, required this.value});
}
