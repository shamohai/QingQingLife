import '../../../../../core/utils/json_value.dart';
import 'service_product_detail_model.dart';

/// 积分商城预下单订单信息接收人类型
enum RecvrType {
  /// 收货地址（实物商品）
  shipAddress(0),

  /// 充值账号或者接收卡密的手机号
  recvrMobile(1),

  /// 不需要接收信息（App 内部卡券）
  none(-1);

  final int value;
  const RecvrType(this.value);

  factory RecvrType.fromValue(int? value) {
    switch (value) {
      case 0:
        return RecvrType.shipAddress;
      case 1:
        return RecvrType.recvrMobile;
      default:
        return RecvrType.none;
    }
  }
}

/// 积分预下单订单类型
enum OrderType {
  /// 青稞粒/自营积分订单 (SubmitCreditOrder API)
  creditOrder(2),

  /// 服务券兑换订单 (SubmitServiceCouponIntegralOrder API)
  serviceCouponBuyOrder(23),

  /// 百礼汇第三方积分订单 (SubmitBaiLiHuiOrder API)
  baiLiHuiIntegralOrder(25),

  /// 未知订单类型
  unknown(-1);

  final int value;
  const OrderType(this.value);

  factory OrderType.fromValue(int? value) {
    switch (value) {
      case 2:
        return OrderType.creditOrder;
      case 23:
        return OrderType.serviceCouponBuyOrder;
      case 25:
        return OrderType.baiLiHuiIntegralOrder;
      default:
        return OrderType.unknown;
    }
  }
}

/// 预下单信息模型 (`LCS__Api__Handler__Order__DealPreCreditOrderInfo`)
class PreCreditOrderInfoModel {
  final RecvrType recvrType;
  final OrderType orderType;
  final int? totalPoints;
  final int credit;
  final int redeemableQuantity;

  /// 默认充值账号（虚拟产品），对应接口字段 defaultrechargemobile
  final String defaultRechargeMobile;
  final ServiceProductDetail? product;
  final Map<String, dynamic>? rawData;

  const PreCreditOrderInfoModel({
    required this.recvrType,
    this.orderType = OrderType.unknown,
    this.totalPoints,
    this.credit = 0,
    this.redeemableQuantity = 0,
    this.defaultRechargeMobile = '',
    this.product,
    this.rawData,
  });

  factory PreCreditOrderInfoModel.fromJson(Map<String, dynamic> json) {
    final order = json['order'] as Map<String, dynamic>?;
    final products = [for (final store in asMapList(json['stores'])) ...asMapList(store['products'])];
    final firstProduct = products.isNotEmpty ? products.first : json['product'] as Map<String, dynamic>?;

    final credit = (json['credit'] as num?)?.toInt() ?? 0;
    final quantity = (firstProduct?['num'] as num?)?.toInt() ?? 0;
    final creditCount = (firstProduct?['creditcount'] as num?)?.toInt() ?? 0;
    final totalPoints = (json['totalpoints'] as num?)?.toInt() ?? creditCount * (quantity > 0 ? quantity : 1);

    final productDetail = firstProduct == null
        ? null
        : ServiceProductDetail.fromJson(<String, dynamic>{
            ...firstProduct,
            'name': firstProduct['productname'],
            'carouselimg': firstProduct['imgurl'],
            'stocknum': firstProduct['num'],
            'iscredit': true,
          });

    return PreCreditOrderInfoModel(
      recvrType: RecvrType.fromValue(asIntOrNull(order?['recvrtype'] ?? json['recvrtype'])),
      orderType: OrderType.fromValue(asIntOrNull(order?['ordertype'] ?? json['ordertype'])),
      totalPoints: totalPoints,
      credit: credit,
      redeemableQuantity: quantity,
      defaultRechargeMobile: json['defaultrechargemobile'] as String? ?? '',
      product: productDetail,
      rawData: json,
    );
  }
}
