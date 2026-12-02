import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/features/notification/domain/models/notification_models.dart';

void main() {
  group('NotificationTypeStat.displayName', () {
    test('uses the updated labels without changing the API value', () {
      const expectedLabels = {'全部': '全部通知', '系统消息': '系统通知', '订单提醒': '订单通知'};

      for (final entry in expectedLabels.entries) {
        final stat = NotificationTypeStat(typeName: entry.key, count: 0, icon: '', typeValue: 0, unreadCount: 0);

        expect(stat.displayName, entry.value);
        expect(stat.typeName, entry.key);
      }
    });

    test('keeps other API-provided labels and falls back for an empty value', () {
      const serviceStat = NotificationTypeStat(typeName: '服务通知', count: 0, icon: '', typeValue: 0, unreadCount: 0);
      const emptyStat = NotificationTypeStat(typeName: '  ', count: 0, icon: '', typeValue: 0, unreadCount: 0);

      expect(serviceStat.displayName, '服务通知');
      expect(emptyStat.displayName, '通知');
    });
  });
}
