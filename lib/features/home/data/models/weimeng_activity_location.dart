/// Required values for constructing Weimeng and shared activity H5 virtual-path queries.
class WeimengActivityLocation {
  final String token;
  final String accessToken;
  final String longitude;
  final String latitude;
  final String province;
  final String city;
  final String district;
  final String address;

  const WeimengActivityLocation({
    required this.token,
    required this.accessToken,
    required this.longitude,
    required this.latitude,
    required this.province,
    required this.city,
    required this.district,
    required this.address,
  });
}

/// Builds the activity H5 URL according to activity type (homepage activities use accesstoken, shared links use token).
Uri buildWeimengActivityUri(Uri uri, WeimengActivityLocation location, {String? activityType, String? timestamp}) {
  final tValue = timestamp ?? (DateTime.now().millisecondsSinceEpoch.toString());
  final fragmentParts = uri.fragment.split('?');
  final fragmentPath = fragmentParts.first;
  final fragmentQuery = fragmentParts.length > 1 ? fragmentParts.sublist(1).join('?') : '';

  final actType = activityType?.trim().toLowerCase() ?? '';

  final fragmentParameters = <String, String>{
    if (fragmentQuery.isNotEmpty) ...Uri.splitQueryString(fragmentQuery),
  };

  if (actType == 'drinkmapactivity') {
    fragmentParameters['lnglat'] = '${location.longitude},${location.latitude}';
    fragmentParameters['province'] = location.province;
    fragmentParameters['area'] = location.city;
    fragmentParameters['accesstoken'] = location.accessToken;
  } else if (actType == 'drinkrankactivity') {
    fragmentParameters['lnglat'] = '${location.longitude},${location.latitude}';
    fragmentParameters['province'] = location.province;
    fragmentParameters['accesstoken'] = location.accessToken;
  } else {
    fragmentParameters['lnglat'] = '${location.longitude},${location.latitude}';
    fragmentParameters['province'] = location.province;
    fragmentParameters['city'] = location.city;
    fragmentParameters['district'] = location.district;
    fragmentParameters['address'] = location.address;
    fragmentParameters['token'] = location.token;
  }

  final encodedFragmentParameters = fragmentParameters.entries
      .map((entry) => '${Uri.encodeQueryComponent(entry.key)}=${Uri.encodeQueryComponent(entry.value)}')
      .join('&');
  final nextFragment = fragmentQuery.isEmpty && fragmentPath.isEmpty ? '?$encodedFragmentParameters' : '$fragmentPath?$encodedFragmentParameters';
  final outerParameters = <String, String>{...uri.queryParameters, 't': tValue};
  final outerQuery = Uri(queryParameters: outerParameters).query;
  final withoutFragment = uri.toString().split('#').first;
  final separator = Uri.parse(withoutFragment).hasQuery ? '&' : '?';
  return Uri.parse('$withoutFragment$separator$outerQuery#$nextFragment');
}
