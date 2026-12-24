import '../../network/api_response.dart';
import '../../utils/json_value.dart';

/// 短信业务类型，与后端 `SmsType` 枚举值对应。
enum SmsType {
  bindUserMobile(3);

  const SmsType(this.value);

  final int value;
}

/// 认证业务仓库接口
///
/// 定义了用户登录、登出、身份核验及个人信息获取的核心协议。
/// 具体实现类（如 AuthRepositoryImpl）应负责与 ApiClient 交互并处理持久化（Token 存储）。
abstract class AuthRepository {
  /// 发起手机号 + 验证码的登录请求
  Future<ApiResponse<AuthResult>> loginWithPhone({required String phone, required String code});

  /// 微信第三方登录授权请求
  Future<ApiResponse<AuthResult>> loginWithWeChat();

  /// 微信授权登录后传入 code 换取 Token，code 由 fluwx 授权回调获取
  Future<ApiResponse<AuthResult>> loginWithWeChatCode({required String code});

  /// 微信登录要求补充手机号时，使用手机号、短信验证码和原微信 code 重试登录。
  Future<ApiResponse<AuthResult>> phoneBind({required String phone, required String code, required String wechatCode});

  /// 获取指定手机号的短信验证码
  Future<ApiResponse<void>> sendSmsCode({required String phone, required SmsType smsType});

  /// 退出当前会话，清理本地持久化的 Token 和用户信息
  /// 退出当前会话：调用服务端 /api/sys/logout，并清理本地持久化的 Token 和用户信息
  Future<ApiResponse<void>> logout();

  /// 注销当前账号：调用服务端 /api/sys/deluser，操作不可逆，成功后清理本地所有数据
  Future<ApiResponse<void>> deleteAccount();

  /// 获取当前已登录用户的详细资料
  Future<ApiResponse<UserInfo>> getCurrentUser();

  /// 使用指定的 authtoken / devid 校验凭证是否仍有效，不读写本地登录态。
  ///
  /// 供 Web 测试登录在切换登录态前调用：先确认凭证有效，避免过期 token
  /// 被当作正常登录写入后触发整套数据刷新，再被 107 送回未登录。
  Future<ApiResponse<UserInfo>> validateCredentials({required String authToken, required String deviceId});

  /// 检查当前是否存在有效的登录状态（通常基于 Token 是否存在）
  Future<bool> isLoggedIn();
}

/// 认证操作后的结果封装对象
class AuthResult {
  /// 服务端 authtoken（整数 ID 转字符串），是唯一的登录凭证。
  /// 由 `SessionNotifier.login` 写入 SecureStorage，不再另存第二份。
  final String accessToken;
  final UserInfo userInfo;

  const AuthResult({required this.accessToken, required this.userInfo});

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    // 后端返回 authtoken（int），直接取整数字段
    final authToken = json['authtoken'];
    if (authToken == null) {
      throw FormatException('登录响应缺少 authtoken，响应字段: ${json.keys.join(', ')}');
    }
    final accessToken = authToken.toString();
    final userInfo = UserInfo.fromJson(json);
    return AuthResult(accessToken: accessToken, userInfo: userInfo);
  }
}

/// 用户领域实体对象
///
/// 兼容登录接口返回的扁平字段，以及 getmyprofile 返回的
/// baseprofile / rankinfo 嵌套字段。
class UserInfo {
  final String id; // userrid
  final String nickname; // username
  final String? avatarUrl; // avatar（后端可能返回 [URL](URL) markdown 格式）
  final int points; // paycredit / paycredits
  final int memberLevel; // rankinfo.userrid / rankcredits
  final String? phone; // mobile
  final int expiringPoints;
  final int growthValue;
  final int nextLevelStart;
  final int nextLevelEnd;
  final String levelName;
  final String levelIconUrl; // rankinfo.iconurl
  final DateTime? levelExpireDate;
  final int gender; // 0 未知 / 1 男 / 2 女
  final String genderName; // gendername
  final DateTime? birthday; // birthday
  final String? address; // address（getmyprofile 顶层的地址文本）
  final int tianyoudeValue; // baseprofile.apprankcredit（天佑德值/等级积分）

  const UserInfo({
    required this.id,
    required this.nickname,
    this.avatarUrl,
    this.points = 0,
    this.memberLevel = 1,
    this.phone,
    this.expiringPoints = 0,
    this.growthValue = 0,
    this.nextLevelStart = 0,
    this.nextLevelEnd = 0,
    this.levelName = '',
    this.levelIconUrl = '',
    this.levelExpireDate,
    this.gender = 0,
    this.genderName = '',
    this.birthday,
    this.address,
    this.tianyoudeValue = 0,
  });

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    final baseProfile = json['baseprofile'] as Map<String, dynamic>?;
    final rankInfo = json['rankinfo'] as Map<String, dynamic>?;
    // getmyprofile 返回 baseprofile / rankinfo 嵌套结构；登录接口返回扁平字段。
    if ((baseProfile?.isNotEmpty ?? false) || (rankInfo?.isNotEmpty ?? false)) {
      return UserInfo._fromProfileJson(json, baseProfile ?? const <String, dynamic>{}, (rankInfo?.isNotEmpty ?? false) ? rankInfo! : json);
    }
    return UserInfo._fromLoginJson(json);
  }

  /// 登录接口（/api/sys/user/login、/api/sys/app/login）的扁平响应。
  factory UserInfo._fromLoginJson(Map<String, dynamic> json) {
    final address = asString(json['address']).trim();
    return UserInfo(
      id: asString(json['userrid']),
      nickname: asString(json['username']),
      avatarUrl: _cleanAvatarUrl(json['avatar'] as String?),
      points: asInt(json['paycredits']),
      memberLevel: asIntOrNull(json['rankcredits']) ?? 1,
      phone: json['mobile'] as String?,
      expiringPoints: asInt(json['aboutexpirecredit']),
      gender: asInt(json['gender']),
      genderName: asString(json['gendername']),
      birthday: asDateTime(json['birthday']),
      address: address.isEmpty ? null : address,
      tianyoudeValue: asInt(json['apprankcredit']),
    );
  }

  /// getmyprofile 的 baseprofile / rankinfo 嵌套响应。
  factory UserInfo._fromProfileJson(Map<String, dynamic> json, Map<String, dynamic> baseProfile, Map<String, dynamic> rankInfo) {
    final address = asString(json['address']).trim();
    return UserInfo(
      id: asString(baseProfile['userrid'] ?? json['userrid']),
      nickname: asString(baseProfile['nickname']),
      avatarUrl: _cleanAvatarUrl(baseProfile['avatar'] as String?),
      points: asInt(baseProfile['paycredit']),
      memberLevel: asIntOrNull(rankInfo['userrid']) ?? 1,
      phone: baseProfile['mobile'] as String?,
      expiringPoints: asInt(baseProfile['aboutexpirecredit']),
      growthValue: asInt(rankInfo['currentrankstart']),
      nextLevelStart: asInt(rankInfo['nextrankstart']),
      nextLevelEnd: asInt(rankInfo['nextrankend']),
      levelName: asString(rankInfo['userridname']),
      levelIconUrl: asString(rankInfo['iconurl']).trim(),
      levelExpireDate: asDateTime(rankInfo['expiredate']),
      gender: asInt(baseProfile['gender']),
      genderName: asString(baseProfile['gendername']),
      birthday: asDateTime(baseProfile['birthday']),
      address: address.isEmpty ? null : address,
      tianyoudeValue: asInt(baseProfile['apprankcredit']),
    );
  }

  /// 清理 avatar 字段：后端可能返回 [https://...](https://...) 格式的 markdown 链接
  static String? _cleanAvatarUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    final match = RegExp(r'\[(https?://[^\]]+)\]\(\1\)').firstMatch(url);
    if (match != null) return match.group(1);
    return url.startsWith('http') ? url : null;
  }
}
