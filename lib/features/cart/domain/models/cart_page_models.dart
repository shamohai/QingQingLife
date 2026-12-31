class CartDisplayItem {
  const CartDisplayItem({
    required this.id,
    required this.imageUrl,
    required this.name,
    required this.priceCents,
    required this.quantity,
    required this.selected,
    this.productId,
    this.volumeLabel = '52%vol',
    this.flavorLabel = '清香型',
  });

  final String id;
  final String imageUrl;
  final String name;
  final int priceCents;
  final int quantity;
  final bool selected;

  /// 服务端商品 id（pid）。本地加入的推荐商品没有该值，不调用服务端接口。
  final int? productId;
  final String volumeLabel;
  final String flavorLabel;

  CartDisplayItem copyWith({int? quantity, bool? selected}) {
    return CartDisplayItem(
      id: id,
      productId: productId,
      imageUrl: imageUrl,
      name: name,
      priceCents: priceCents,
      quantity: quantity ?? this.quantity,
      selected: selected ?? this.selected,
      volumeLabel: volumeLabel,
      flavorLabel: flavorLabel,
    );
  }
}

/// CalculateShopProduct 的入参：参与计价的商品。
class CartPriceLine {
  const CartPriceLine({required this.pid, required this.num});

  final int pid;
  final int num;
}

/// CalculateShopProduct 的返回：商品总计与优惠总计（分）。
class CartPriceSummary {
  const CartPriceSummary({required this.totalCents, required this.discountCents});

  static const zero = CartPriceSummary(totalCents: 0, discountCents: 0);

  final int totalCents;
  final int discountCents;
}

class CartRecommendation {
  const CartRecommendation({
    required this.id,
    required this.imageUrl,
    required this.name,
    required this.priceCents,
    required this.originalPriceCents,
    required this.memberPriceCents,
    this.volumeLabel = '52%vol',
    this.flavorLabel = '清香型',
  });

  final String id;
  final String imageUrl;
  final String name;
  final int priceCents;
  final int originalPriceCents;
  final int memberPriceCents;
  final String volumeLabel;
  final String flavorLabel;
}

class CartPageSeedData {
  const CartPageSeedData({required this.addresses, required this.items, required this.recommendations, this.invalidItems = const []});

  final List<String> addresses;
  final List<CartDisplayItem> items;
  final List<CartRecommendation> recommendations;

  /// 失效商品（invalidproduct）：只展示，不参与勾选与计价。
  final List<CartDisplayItem> invalidItems;
}
