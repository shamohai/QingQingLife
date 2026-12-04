import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../points/mall/data/models/get_recommend_product_list_model.dart';
import '../../../points/mall/data/models/get_credit_product_list_model.dart';
import '../../../../core/presentation/paging/paging_controller_mixin.dart';
import '../../../../core/presentation/paging/paging_list_view.dart';
import '../../../../core/providers/repository_providers.dart';

/// 首页热卖商品分页 Notifier
/// 接口：POST /api/product/getrecommendproductlist，positioncode=APP_HOME
class HomeHotProductsNotifier extends PagingNotifier<CreditMallProduct> {
  @override
  int get pageSize => 10;

  @override
  Future<PagingResult<CreditMallProduct>> fetchPage(int page, int pageSize) async {
    final repository = ref.read(pointsRepositoryProvider);
    final response = await repository.getRecommendProductList(positionCode: 'APP_HOME');
    if (!response.success || response.data == null) {
      throw Exception(response.message);
    }
    final items = response.data!;
    return PagingResult<CreditMallProduct>(
      items: items,
      hasMore: false, // 推荐位接口为一次性返回，无分页
      totalItems: items.length,
      totalPages: 1,
    );
  }
}

final homeHotProductsProvider = NotifierProvider.autoDispose<HomeHotProductsNotifier, PagingData<CreditMallProduct>>(HomeHotProductsNotifier.new);

/// 首页底部推荐商品分页 Notifier（调用 GetCreditProductList 接口）
/// 接口：POST /api/product/getcreditproductlist，sort=1, asc=false
class HomeRecommendCreditProductsNotifier extends PagingNotifier<CreditProductItem> {
  @override
  int get pageSize => 10;

  @override
  Future<PagingResult<CreditProductItem>> fetchPage(int page, int pageSize) async {
    final repository = ref.read(pointsRepositoryProvider);
    final response = await repository.getCreditProductList(page: page, pageSize: pageSize, sort: 1, asc: false);
    if (!response.success || response.data == null) {
      throw Exception(response.message);
    }
    final data = response.data!;
    final totalPages = pageSize > 0 ? (data.total / pageSize).ceil() : 1;
    return PagingResult<CreditProductItem>(
      items: data.products,
      // 空页或已达到后端给出的总页数即终止，避免 hasMore 与实际数据不一致时无限翻页
      hasMore: data.products.isNotEmpty && data.hasMore && page < totalPages,
      totalItems: data.total,
      totalPages: totalPages,
    );
  }
}

final homeRecommendCreditProductsProvider = NotifierProvider.autoDispose<HomeRecommendCreditProductsNotifier, PagingData<CreditProductItem>>(
  HomeRecommendCreditProductsNotifier.new,
);
