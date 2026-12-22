/// 获取青稞粒商品列表（GetCreditProductList）响应模型
///
/// 接口：POST /api/product/getcreditproductlist
library;

import '../../../../../core/utils/json_value.dart';
import 'get_recommend_product_list_model.dart';

/// 青稞粒商品列表项
class CreditProductItem {
  final int productId;
  final CreditProductType productType;
  final String productName;
  final String imgUrl;

  /// 积分售价
  final int creditPrice;

  /// 市场价（元），用于展示划线原价
  final double marketPrice;

  final int? stock;
  final int praise;
  final int commentCount;
  final int storeId;
  final String? warning;

  /// 是否是积分产品（Boolean 字段：iscredit）
  final bool isCredit;

  const CreditProductItem({
    required this.productId,
    required this.productType,
    required this.productName,
    required this.imgUrl,
    required this.creditPrice,
    this.marketPrice = 0,
    this.stock,
    required this.praise,
    required this.commentCount,
    required this.storeId,
    this.warning,
    this.isCredit = false,
  });

  bool get isService => isCredit;

  factory CreditProductItem.fromJson(Map<String, dynamic> json) {
    return CreditProductItem(
      productId: asInt(json['productid']),
      productType: CreditProductType.fromJson(json['producttype']),
      productName: asString(json['productname']),
      imgUrl: asString(json['imgurl']),
      creditPrice: asInt(json['creditcount']),
      marketPrice: asDouble(json['marketprice']),
      stock: asIntOrNull(json['stock']),
      praise: asInt(json['praise']),
      commentCount: asInt(json['commentcount']),
      storeId: asInt(json['storeid']),
      warning: json['warning'] as String?,
      isCredit: asBool(json['iscredit']),
    );
  }
}

/// 青稞粒商品列表响应数据
class CreditProductListData {
  final List<CreditProductItem> products;
  final int total;
  final int page;
  final int pageSize;

  const CreditProductListData({required this.products, required this.total, required this.page, required this.pageSize});

  bool get hasMore {
    if (products.isEmpty) return false;
    if (pageSize > 0 && products.length < pageSize) return false;
    return page * pageSize < total;
  }

  factory CreditProductListData.fromJson(Map<String, dynamic> json) {
    final products = asList(json['products'], CreditProductItem.fromJson);
    return CreditProductListData(
      products: products,
      total: asIntOrNull(json['totalcount']) ?? products.length,
      page: asIntOrNull(json['page']) ?? 1,
      pageSize: asIntOrNull(json['pagesize']) ?? products.length,
    );
  }
}
