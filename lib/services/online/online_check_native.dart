import 'dart:async';
import 'dart:io';

bool initialOnline() => true;

void watchOnline(void Function(bool) onChange) {
  // 앱을 켤 때 한 번, 그 뒤 30초마다 확인해요.
  Future<void> tick() async => onChange(await checkOnline());
  tick();
  Timer.periodic(const Duration(seconds: 30), (_) => tick());
}

Future<bool> checkOnline() async {
  try {
    final r = await InternetAddress.lookup('en.dict.naver.com')
        .timeout(const Duration(seconds: 3));
    return r.isNotEmpty && r.first.rawAddress.isNotEmpty;
  } catch (_) {
    return false;
  }
}
