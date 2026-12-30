import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/shop_mock_catalog.dart';
import '../../domain/models/shop_catalog.dart';

/// 特色商城目录数据 Provider。
///
/// MOCK: 后端接口尚未提供，当前返回设计稿 Mock 数据；
/// 接口就绪后只需在此处替换为真实 Repository / DataSource 调用，页面与 Widget 无需改动。
final shopCatalogProvider = AsyncNotifierProvider<ShopCatalogNotifier, ShopCatalog>(() => ShopCatalogNotifier(), name: 'shopCatalogProvider');

class ShopCatalogNotifier extends AsyncNotifier<ShopCatalog> {
  @override
  Future<ShopCatalog> build() async {
    ref.keepAlive();
    return shopMockCatalog;
  }
}

/// 当前选中的金刚区入口 ID
final shopSelectedEntryProvider = NotifierProvider<ShopSelectedEntryNotifier, String>(ShopSelectedEntryNotifier.new, name: 'shopSelectedEntryProvider');

class ShopSelectedEntryNotifier extends Notifier<String> {
  @override
  String build() => 'qingzang';

  void select(String id) => state = id;
}

/// 当前选中的左侧分类 ID
final shopSelectedCategoryProvider = NotifierProvider<ShopSelectedCategoryNotifier, String>(
  ShopSelectedCategoryNotifier.new,
  name: 'shopSelectedCategoryProvider',
);

class ShopSelectedCategoryNotifier extends Notifier<String> {
  @override
  String build() => 'baijiu';

  void select(String id) => state = id;
}
