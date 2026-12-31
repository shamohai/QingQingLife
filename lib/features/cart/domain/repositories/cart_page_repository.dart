import '../../../../core/network/api_response.dart';
import '../models/cart_page_models.dart';

abstract interface class CartPageRepository {
  Future<ApiResponse<CartPageSeedData>> loadSeedData();

  /// 修改购物车商品数量或删除（delete: true）。
  Future<ApiResponse<void>> setShopCartProduct({required int pid, required int num, required bool delete});

  /// 计算勾选商品的商品总计与优惠总计。
  Future<ApiResponse<CartPriceSummary>> calculateShopProduct(List<CartPriceLine> lines);
}
