import 'package:flutter/foundation.dart';

/// 特色商城金刚区入口
@immutable
class ShopEntry {
  const ShopEntry({required this.id, required this.title, required this.iconAsset});

  final String id;
  final String title;
  final String iconAsset;
}

/// 特色商城左侧分类
@immutable
class ShopCategory {
  const ShopCategory({required this.id, required this.name});

  final String id;
  final String name;
}

/// 特色商城商品（价格以 int 分存储，遵循项目金额规范）
@immutable
class ShopProduct {
  const ShopProduct({required this.id, required this.title, required this.priceCents, required this.imageAsset, required this.isSelfOperated});

  final String id;
  final String title;
  final int priceCents;
  final String imageAsset;
  final bool isSelfOperated;
}

/// 分类对应的右侧内容（Banner + 商品列表）
@immutable
class ShopSectionContent {
  const ShopSectionContent({required this.bannerAsset, required this.products});

  final String bannerAsset;
  final List<ShopProduct> products;
}

/// 特色商城页面目录数据
@immutable
class ShopCatalog {
  const ShopCatalog({required this.entries, required this.categories, required this.sections});

  final List<ShopEntry> entries;
  final List<ShopCategory> categories;
  final Map<String, ShopSectionContent> sections;
}
