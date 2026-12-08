import 'package:material_ui/material_ui.dart';

import 'online_check_native.dart'
    if (dart.library.js_interop) 'online_check_web.dart';

/// 인터넷 연결 상태
/// 웹: 브라우저의 온라인/오프라인 신호를 따라가요.
/// 휴대폰 앱: 사전 사이트에 닿는지 확인해요.
class OnlineStatus {
  OnlineStatus._() {
    online.value = initialOnline();
    watchOnline((v) => online.value = v);
  }

  static final instance = OnlineStatus._();

  final online = ValueNotifier<bool>(true);

  /// 지금 연결돼 있는지 다시 확인해요.
  Future<bool> check() async {
    final v = await checkOnline();
    online.value = v;
    return v;
  }
}
