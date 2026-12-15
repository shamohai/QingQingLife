/// 首页 4 个模块接口响应数据模型（POST /api/common/app/gethomeinfo）
library;

import 'package:qingqinglife/core/utils/json_value.dart';
import 'package:qingqinglife/features/home/presentation/widgets/home_hot_products.dart';
import 'package:qingqinglife/features/points/mall/data/models/get_recommend_product_list_model.dart';
import 'package:qingqinglife/features/product/domain/repositories/product_repository.dart';

import 'carousel_model.dart';

/// 首页 5 个模块响应聚合模型（POST /api/common/app/gethomeinfo）
class HomeInfoModel {
  final List<HomeNavListModel> navList;
  final HomeMonthlyServiceInfoModel? monthlyServiceInfo;
  final HomeOnlineActivityInfoModel? onlineActivityInfo;
  final HomeOfflineActivityInfoModel? offlineActivityInfo;
  final List<CreditMallProduct> recommendProducts;
  final List<HomeCreditLogModel> creditLogs;

  const HomeInfoModel({
    required this.navList,
    this.monthlyServiceInfo,
    this.onlineActivityInfo,
    this.offlineActivityInfo,
    this.recommendProducts = const <CreditMallProduct>[],
    this.creditLogs = const <HomeCreditLogModel>[],
  });

  factory HomeInfoModel.fromJson(Map<String, dynamic> json) {
    // 1. navlist (金刚区)
    final navList = asList(json['navlist'], HomeNavListModel.fromJson);

    // 2. monthlyserviceinfo (每月权益)
    final monthlyServiceInfo = json['monthlyserviceinfo'] == null
        ? null
        : HomeMonthlyServiceInfoModel.fromJson(json['monthlyserviceinfo'] as Map<String, dynamic>);

    // 3. 新接口在线活动字段在根对象下分别返回。
    final activityBlocks = <HomeActivityBlockModel>[
      for (final entry in const <String>['drinkmapactivity', 'drinkrankactivity'])
        if (json[entry] != null) HomeActivityBlockModel.fromJson(json[entry] as Map<String, dynamic>, id: entry),
    ];
    final onlineActivityInfo = activityBlocks.isEmpty ? null : HomeOnlineActivityInfoModel(title: '线上活动', blocks: activityBlocks);

    // 4. offlineactivityinfo (线下活动)
    final offlineActivityInfo = json['offlineactivityinfo'] == null
        ? null
        : HomeOfflineActivityInfoModel.fromJson(json['offlineactivityinfo'] as Map<String, dynamic>);

    // 5. recommendproducts (热门兑换 / 热门商品)
    final recommendProducts = asList(json['recommendproducts'], CreditMallProduct.fromJson);

    // 6. creditlogs (兑换记录)
    final creditLogs = asList(json['creditlogs'], HomeCreditLogModel.fromJson);

    return HomeInfoModel(
      navList: navList,
      monthlyServiceInfo: monthlyServiceInfo,
      onlineActivityInfo: onlineActivityInfo,
      offlineActivityInfo: offlineActivityInfo,
      recommendProducts: recommendProducts,
      creditLogs: creditLogs,
    );
  }

  List<HomeKingKongItem> toKingKongItems() {
    return navList.map((e) => e.toKingKongItem()).toList();
  }

  List<HomeMonthlyBenefit> toMonthlyBenefits() {
    return monthlyServiceInfo?.toMonthlyBenefits() ?? [];
  }

  List<HomeActivityBlock> toActivityBlocks() {
    return onlineActivityInfo?.toActivityBlocks() ?? [];
  }

  List<HomeTopicActivityBlock> toTopicActivityBlocks() {
    return offlineActivityInfo?.toTopicActivityBlocks() ?? [];
  }

  List<ExchangeRecord> toExchangeRecords() {
    return creditLogs.map((e) => e.toExchangeRecord()).toList();
  }
}

/// 兑换记录模型 (creditlogs)
class HomeCreditLogModel {
  final int logId;
  final String userName;
  final int payCredits;
  final String logTime;
  final String timeAgo;
  final String actionText;

  const HomeCreditLogModel({
    this.logId = 0,
    required this.userName,
    this.payCredits = 0,
    this.logTime = '',
    required this.timeAgo,
    required this.actionText,
  });

  factory HomeCreditLogModel.fromJson(Map<String, dynamic> json) {
    return HomeCreditLogModel(
      logId: asInt(json['logid']),
      userName: asString(json['nickname']),
      payCredits: asInt(json['paycredits']),
      logTime: asString(json['logtime']),
      timeAgo: asString(json['friendlytime']),
      actionText: asString(json['title']),
    );
  }

  ExchangeRecord toExchangeRecord() {
    return ExchangeRecord(
      userName: userName,
      timeAgo: timeAgo,
      actionText: actionText,
    );
  }
}

/// 1. 金刚区导航数据模型 (navlist)
class HomeNavListModel {
  final String id;
  final String title;
  final String iconUrl;
  final String actionUrl;
  final JumpType jumpType;

  const HomeNavListModel({required this.id, required this.title, required this.iconUrl, required this.actionUrl, required this.jumpType});

  factory HomeNavListModel.fromJson(Map<String, dynamic> json) {
    return HomeNavListModel(
      id: '',
      title: asString(json['title']),
      iconUrl: asString(json['icon']).replaceAll('&amp;', '&'),
      actionUrl: asString(json['link']),
      jumpType: JumpType.fromJson(json['jumptype']),
    );
  }

  HomeKingKongItem toKingKongItem() {
    return HomeKingKongItem(iconUrl: iconUrl, label: title, actionUrl: actionUrl.isNotEmpty ? actionUrl : null, jumpType: jumpType);
  }
}

/// 2. 每月权益数据模型 (monthlyserviceinfo)
class HomeMonthlyServiceInfoModel {
  final int serviceId;
  final String title;
  final String subtitle;
  final bool isReceived; // 当月权益优惠券已领取
  final bool settlemented; // 已发货\已兑换\已核销
  final int userServiceId;
  final int settlmentedPid; // 本月已核销的产品id
  final List<HomeMonthlyProductModel> productList;

  const HomeMonthlyServiceInfoModel({
    this.serviceId = 0,
    required this.title,
    this.subtitle = '',
    this.isReceived = false,
    this.settlemented = false,
    this.userServiceId = 0,
    this.settlmentedPid = 0,
    required this.productList,
  });

  factory HomeMonthlyServiceInfoModel.fromJson(Map<String, dynamic> json) {
    final serviceId = asInt(json['serviceid']);
    final userServiceId = asInt(json['userserviceid']);
    final isReceived = asBool(json['isreceived']);
    final settlemented = asBool(json['settlemented']);
    final settlmentedPid = asInt(json['settlmentedpid']);

    final productList = <HomeMonthlyProductModel>[
      for (final item in asMapList(json['productlist']))
        HomeMonthlyProductModel.fromJson(
          item,
          parentServiceId: serviceId,
          parentIsReceived: isReceived || userServiceId > 0,
          parentUserServiceId: userServiceId,
          parentSettlemented: settlemented,
          parentSettlmentedPid: settlmentedPid,
        ),
    ];

    return HomeMonthlyServiceInfoModel(
      serviceId: serviceId,
      title: asString(json['title']).isEmpty ? '每月权益' : asString(json['title']),
      subtitle: asString(json['subtitle']),
      isReceived: isReceived,
      settlemented: settlemented,
      userServiceId: userServiceId,
      settlmentedPid: settlmentedPid,
      productList: productList,
    );
  }

  List<HomeMonthlyBenefit> toMonthlyBenefits() {
    return productList.map((e) => e.toMonthlyBenefit()).toList();
  }
}

/// 每月权益商品项 (monthlyserviceinfo.productlist)
class HomeMonthlyProductModel {
  final String id;
  final String title;
  final String imageUrl;
  final String actionUrl;
  final int userServiceId;
  final bool isReceived; // 当月权益优惠券已领取
  final bool settlemented; // 已发货\已兑换\已核销
  final int serviceId;
  final int settlmentedPid; // 本月已核销的产品id

  const HomeMonthlyProductModel({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.actionUrl,
    this.userServiceId = 0,
    this.isReceived = false,
    this.settlemented = false,
    this.serviceId = 0,
    this.settlmentedPid = 0,
  });

  factory HomeMonthlyProductModel.fromJson(
    Map<String, dynamic> json, {
    required int parentServiceId,
    required bool parentIsReceived,
    required int parentUserServiceId,
    required bool parentSettlemented,
    required int parentSettlmentedPid,
  }) {
    return HomeMonthlyProductModel(
      id: (json['pid'] ?? parentServiceId).toString(),
      title: asString(json['productname']).trim(),
      imageUrl: asString(json['productimg']).replaceAll('&amp;', '&'),
      actionUrl: '',
      userServiceId: parentUserServiceId,
      isReceived: parentIsReceived,
      settlemented: parentSettlemented,
      serviceId: parentServiceId,
      settlmentedPid: parentSettlmentedPid,
    );
  }

  HomeMonthlyBenefit toMonthlyBenefit() {
    return HomeMonthlyBenefit(
      id: id,
      title: title,
      imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
      actionUrl: actionUrl.isNotEmpty ? actionUrl : null,
      userServiceId: userServiceId,
      isReceived: isReceived,
      settlemented: settlemented,
      serviceId: serviceId,
      settlmentedPid: settlmentedPid,
    );
  }
}

/// 3. 线上活动模块数据模型 (onlineactivityinfo)
class HomeOnlineActivityInfoModel {
  final String title;
  final List<HomeActivityBlockModel> blocks;

  const HomeOnlineActivityInfoModel({required this.title, required this.blocks});

  List<HomeActivityBlock> toActivityBlocks() {
    return blocks.map((e) => e.toActivityBlock()).toList();
  }
}

/// 线上活动单块数据模型
class HomeActivityBlockModel {
  final String id;
  final String title;
  final String? imageUrl;
  final String actionUrl;

  const HomeActivityBlockModel({required this.id, required this.title, this.imageUrl, required this.actionUrl});

  factory HomeActivityBlockModel.fromJson(Map<String, dynamic> json, {required String id}) {
    final imageUrl = asString(json['cardimg']).replaceAll('&amp;', '&');
    return HomeActivityBlockModel(id: id, title: '', imageUrl: imageUrl.isEmpty ? null : imageUrl, actionUrl: asString(json['activityurl']));
  }

  HomeActivityBlock toActivityBlock() {
    return HomeActivityBlock(id: id, title: title, imageUrl: imageUrl, actionUrl: actionUrl.isNotEmpty ? actionUrl : null);
  }
}

/// 4. 线下活动模块数据模型 (offlineactivityinfo)
class HomeOfflineActivityInfoModel {
  final String title;
  final List<HomeOfflineBlockModel> blocks;

  const HomeOfflineActivityInfoModel({required this.title, required this.blocks});

  factory HomeOfflineActivityInfoModel.fromJson(Map<String, dynamic> json) {
    return HomeOfflineActivityInfoModel(
      title: asString(json['title']).isEmpty ? '线下活动' : asString(json['title']),
      blocks: asList(json['list'], HomeOfflineBlockModel.fromJson),
    );
  }

  List<HomeTopicActivityBlock> toTopicActivityBlocks() {
    return blocks.map((e) => e.toTopicActivityBlock()).toList();
  }
}

/// 线下活动单块数据模型
class HomeOfflineBlockModel {
  final String id;
  final String title;
  final String imageUrl;
  final String actionUrl;
  final bool isSignup;

  const HomeOfflineBlockModel({required this.id, required this.title, required this.imageUrl, required this.actionUrl, required this.isSignup});

  factory HomeOfflineBlockModel.fromJson(Map<String, dynamic> json) {
    return HomeOfflineBlockModel(
      id: asString(json['id']),
      title: asString(json['title']),
      imageUrl: asString(json['coverurl']).replaceAll('&amp;', '&'),
      actionUrl: asString(json['activityurl']),
      isSignup: asBoolOrNull(json['issignup']) ?? true,
    );
  }

  HomeTopicActivityBlock toTopicActivityBlock() {
    return HomeTopicActivityBlock(
      id: id,
      title: title,
      imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
      actionUrl: actionUrl.isNotEmpty ? actionUrl : null,
      isSignup: isSignup,
    );
  }
}
