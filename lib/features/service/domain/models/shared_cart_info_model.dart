/// 分享购物车入口校验结果。
class SharedCartInfo {
  final int templateId;
  final String headImg;
  final int shareCartId;

  const SharedCartInfo({required this.templateId, required this.headImg, required this.shareCartId});

  factory SharedCartInfo.fromJson(Map<String, dynamic> json) {
    final info = (json['info'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final template = (info['templateinfo'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    return SharedCartInfo(
      templateId: (template['templateid'] as num?)?.toInt() ?? 0,
      headImg: template['headimg'] as String? ?? '',
      shareCartId: (info['sharecartid'] as num?)?.toInt() ?? 0,
    );
  }
}
