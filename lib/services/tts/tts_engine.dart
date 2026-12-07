import 'package:flutter/foundation.dart';

/// 원어민 음성 엔진의 공통 모양
/// 웹: 브라우저 음성 기능(speechSynthesis)을 직접 불러요.
///     아이폰 사파리는 화면을 누른 순간에만 소리를 낼 수 있어서,
///     누른 순간 곧바로(기다림 없이) speak를 불러야 하기 때문이에요.
/// 휴대폰 앱: flutter_tts를 써요.
abstract class TtsEngine {
  /// 음성 목록을 미리 불러와요.
  Future<void> warmUp();

  /// [lang] (en-US / en-GB) 음성이 이 기기에 있는지
  Future<bool> hasVoice(String lang);

  /// [text]를 읽어요. 다 읽으면 [onDone], 실패하면 [onError]를 불러요.
  /// 이 함수 안에서는 기다림(await) 없이 바로 읽기 시작해야 해요.
  void speak(
    String text, {
    required String lang,
    required double speed,
    VoidCallback? onDone,
    ValueChanged<String>? onError,
  });

  /// 진단 기록 (소리가 안 날 때 원인 찾기용)
  List<String> get debugLog;

  /// 읽기를 멈춰요. (멈추면 onDone은 불리지 않아요)
  void stop();
}
