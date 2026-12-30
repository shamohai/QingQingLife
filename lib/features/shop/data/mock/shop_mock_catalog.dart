import '../../domain/models/shop_catalog.dart';

/// MOCK DATA ONLY — 特色商城后端接口尚未提供，此处仅用于蓝湖设计稿 UI 还原。
/// 接口就绪后请删除本文件，并在 shop_catalog_provider.dart 中替换为真实 Repository 调用。
const ShopCatalog shopMockCatalog = ShopCatalog(
  entries: [
    ShopEntry(id: 'wine_service', title: '购酒享服务', iconAsset: 'assets/images/shop/shop_entry_wine_service.png'),
    ShopEntry(id: 'qingzang', title: '青藏特色', iconAsset: 'assets/images/shop/shop_entry_qingzang.png'),
    ShopEntry(id: 'ecommerce', title: '电商特供', iconAsset: 'assets/images/shop/shop_entry_ecommerce.png'),
    ShopEntry(id: 'dingxiang', title: '丁香粮油', iconAsset: 'assets/images/shop/shop_entry_dingxiang.png'),
  ],
  categories: [
    ShopCategory(id: 'baijiu', name: '精品白酒'),
    ShopCategory(id: 'hongjiu', name: '金典红酒'),
    ShopCategory(id: 'whisky', name: '威士忌'),
  ],
  sections: {
    'baijiu': ShopSectionContent(
      bannerAsset: 'assets/images/shop/shop_banner_qingke.png',
      products: [
        ShopProduct(
          id: 'mock_qingke_1',
          title: '天佑德电商专供青稞酒特别版本42度500ml',
          priceCents: 80000,
          imageAsset: 'assets/images/shop/shop_product_qingke_42.png',
          isSelfOperated: true,
        ),
        ShopProduct(
          id: 'mock_qingke_2',
          title: '天佑德电商专供青稞酒特别版本42度500ml',
          priceCents: 80000,
          imageAsset: 'assets/images/shop/shop_product_qingke_42.png',
          isSelfOperated: true,
        ),
        ShopProduct(
          id: 'mock_qingke_3',
          title: '天佑德电商专供青稞酒特别版本42度500ml',
          priceCents: 80000,
          imageAsset: 'assets/images/shop/shop_product_qingke_42.png',
          isSelfOperated: true,
        ),
        ShopProduct(
          id: 'mock_qingke_4',
          title: '天佑德电商专供青稞酒特别版本42度500ml',
          priceCents: 80000,
          imageAsset: 'assets/images/shop/shop_product_qingke_42.png',
          isSelfOperated: true,
        ),
      ],
    ),
    // MOCK: 其余分类暂无真实数据，暂复用同一份设计稿商品，接入 API 后按分类返回。
    'hongjiu': ShopSectionContent(
      bannerAsset: 'assets/images/shop/shop_banner_qingke.png',
      products: [
        ShopProduct(
          id: 'mock_qingke_1',
          title: '天佑德电商专供青稞酒特别版本42度500ml',
          priceCents: 80000,
          imageAsset: 'assets/images/shop/shop_product_qingke_42.png',
          isSelfOperated: true,
        ),
        ShopProduct(
          id: 'mock_qingke_2',
          title: '天佑德电商专供青稞酒特别版本42度500ml',
          priceCents: 80000,
          imageAsset: 'assets/images/shop/shop_product_qingke_42.png',
          isSelfOperated: true,
        ),
      ],
    ),
    'whisky': ShopSectionContent(
      bannerAsset: 'assets/images/shop/shop_banner_qingke.png',
      products: [
        ShopProduct(
          id: 'mock_qingke_1',
          title: '天佑德电商专供青稞酒特别版本42度500ml',
          priceCents: 80000,
          imageAsset: 'assets/images/shop/shop_product_qingke_42.png',
          isSelfOperated: true,
        ),
      ],
    ),
  },
);
