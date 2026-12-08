import 'package:url_launcher/url_launcher.dart';

/// 영한사전 바로가기
/// 웹 앱은 휴대폰·컴퓨터에 깔린 사전 프로그램을 직접 부를 수 없어서,
/// 네이버 영어사전을 열어요. (휴대폰에 네이버 사전 앱이 있으면 앱으로 열릴 수 있어요)
Uri dictionaryUri(String word) => Uri.parse(
  'https://en.dict.naver.com/#/search?query=${Uri.encodeComponent(word)}',
);

Future<bool> openDictionary(String word) =>
    launchUrl(dictionaryUri(word), mode: LaunchMode.externalApplication);
