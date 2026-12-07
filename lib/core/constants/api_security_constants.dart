/// API 安全相关常量
///
/// 对应 JS 版 api.js 中的硬编码值，避免散落在各处。
abstract final class ApiSecurityConstants {
  /// MD5 签名密钥（与后端约定）
  /// 来源：JS api.js sign 计算中的末尾字符串
  static const String signSecret = 'LCSLCSCS';

  /// API 版本号，固定为 1
  static const int apiVersion = 1;

  /// 默认渠道：安卓独立安装包（apk）
  /// 10000000 = iOS；20000000 = 安卓
  static const String defaultChannel = '20000000';

  // 设备 ID 的存储 Key 统一由 AppConstants.deviceIdKey 维护，
  // 此处不再定义第二份，避免两套 Key 导致设备身份不一致。
}
