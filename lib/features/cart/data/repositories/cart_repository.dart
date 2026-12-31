import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/providers.dart';
import '../../../../core/utils/json_value.dart';
import '../../../../core/utils/money.dart';
import '../../domain/models/cart_page_models.dart';
import '../../domain/repositories/cart_page_repository.dart';

/// 统一购物车 Repository 实现
///
/// 购物车商品对接 `/api/order/getshopcartlist`（按店铺分组，这里展开为商品列表）。
/// 收货地址与推荐商品接口尚未接入，仍返回空数据，不提供假数据。
class CartRepository implements CartPageRepository {
  const CartRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<ApiResponse<CartPageSeedData>> loadSeedData() async {
    final response = await apiClient.post<CartPageSeedData>(
      '/api/order/getshopcartlist',
      data: <String, dynamic>{},
      fromJson: (dynamic json) => _parseShopCartList(Map<String, dynamic>.from(json as Map)),
    );
    if (!response.success) return ApiResponse.error(response.message);
    return ApiResponse.success(response.data ?? _emptySeed);
  }

  @override
  Future<ApiResponse<void>> setShopCartProduct({required int pid, required int num, required bool delete}) {
    return apiClient.post<void>('/api/order/setshopcartproduct', data: <String, dynamic>{'pid': pid, 'num': num, 'delete': delete});
  }

  @override
  Future<ApiResponse<CartPriceSummary>> calculateShopProduct(List<CartPriceLine> lines) {
    return apiClient.post<CartPriceSummary>(
      '/api/order/calculateshopproduct',
      data: <String, dynamic>{
        'productlist': [for (final line in lines) <String, dynamic>{'pid': line.pid, 'num': line.num}],
      },
      fromJson: (dynamic json) {
        final source = Map<String, dynamic>.from(json as Map);
        return CartPriceSummary(
          totalCents: Money.fromYuan(asDouble(source['totalamount'])).cents,
          discountCents: Money.fromYuan(asDouble(source['totaldiscount'])).cents,
        );
      },
    );
  }
}

const _emptySeed = CartPageSeedData(addresses: [], items: [], recommendations: []);

/// 解析 `shoplist` 与 `invalidproduct`。失效商品单独返回，不参与勾选与计价。
CartPageSeedData _parseShopCartList(Map<String, dynamic> json) {
  final items = <CartDisplayItem>[];
  for (final shop in asMapList(json['shoplist'])) {
    final storeId = asInt(shop['storeid']);
    for (final product in asMapList(shop['products'])) {
      items.add(_toDisplayItem(storeId, product, selected: true));
    }
  }
  final invalidItems = [
    for (final product in asMapList(json['invalidproduct'])) _toDisplayItem(asInt(product['storeid']), product, selected: false),
  ];
  return CartPageSeedData(addresses: const [], items: items, recommendations: const [], invalidItems: invalidItems);
}

CartDisplayItem _toDisplayItem(int storeId, Map<String, dynamic> product, {required bool selected}) {
  final productId = asInt(product['productid']);
  return CartDisplayItem(
    id: '$storeId-$productId',
    productId: productId,
    imageUrl: asString(product['imgurl']),
    name: asString(product['productname']),
    priceCents: Money.fromYuan(asDouble(product['price'])).cents,
    quantity: asInt(product['num']),
    selected: selected,
    // 接口未返回容量/口味字段，留空，由卡片隐藏标签
    volumeLabel: '',
    flavorLabel: '',
  );
}

final cartPageRepositoryProvider = Provider<CartPageRepository>((ref) {
  return CartRepository(apiClient: ref.read(apiClientProvider));
});

final cartRepositoryProvider = cartPageRepositoryProvider;
