/// /api/promotion/getcreditlist 返回的单条积分流水。
class PointsCreditRecord {
  final String id;
  final String title;
  final int payCredits;
  final String actionTimeText;

  const PointsCreditRecord({required this.id, required this.title, required this.payCredits, required this.actionTimeText});

  int get change => payCredits;

  factory PointsCreditRecord.fromJson(Map<String, dynamic> json) {
    return PointsCreditRecord(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      payCredits: (json['paycredits'] as num?)?.toInt() ?? 0,
      actionTimeText: json['actiontime'] as String? ?? '',
    );
  }
}

/// 积分明细接口的扁平业务数据。
class PointsCreditListData {
  final int totalDecrease;
  final int totalCredit;
  final int totalIncrease;
  final int totalRecords;
  final List<PointsCreditRecord> credits;

  const PointsCreditListData({
    required this.totalDecrease,
    required this.totalCredit,
    required this.totalIncrease,
    required this.totalRecords,
    required this.credits,
  });

  factory PointsCreditListData.fromJson(Map<String, dynamic> json) {
    return PointsCreditListData(
      totalDecrease: (json['totaldecrease'] as num?)?.toInt() ?? 0,
      totalCredit: (json['totalcredit'] as num?)?.toInt() ?? 0,
      totalIncrease: (json['totalincrease'] as num?)?.toInt() ?? 0,
      totalRecords: (json['totalrecords'] as num?)?.toInt() ?? 0,
      credits: (json['credits'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => PointsCreditRecord.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
