import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'tts_engine.dart';

TtsEngine createTtsEngine() => NativeTtsEngine();

/// 휴대폰 앱(안드로이드·아이폰): flutter_tts를 써요.
class NativeTtsEngine implements TtsEngine {
  final FlutterTts _tts = FlutterTts();
  VoidCallback? _onDone;
  int _token = 0;
  bool _ready = false;

  @override
  final List<String> debugLog = [];

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    await _tts.awaitSpeakCompletion(false);
    _tts.setCompletionHandler(() {
      final cb = _onDone;
      _onDone = null;
      cb?.call();
    });
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // 무음 모드여도 소리가 나게
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
      ]);
    }
  }

  @override
  Future<void> warmUp() => _init();

  @override
  Future<bool> hasVoice(String lang) async {
    await _init();
    try {
      final ok = await _tts.isLanguageAvailable(lang);
      return ok == true || ok == 1;
    } catch (_) {
      return false;
    }
  }

  @override
  void speak(
    String text, {
    required String lang,
    required double speed,
    VoidCallback? onDone,
    ValueChanged<String>? onError,
  }) {
    final token = ++_token;
    () async {
      await _init();
      await _tts.stop();
      if (token != _token) return;
      await _tts.setLanguage(lang);
      // 휴대폰은 0.5가 보통 빠르기라서 절반으로 맞춰요.
      await _tts.setSpeechRate((speed * 0.5).clamp(0.1, 1.0));
      _onDone = onDone;
      try {
        await _tts.speak(text);
        debugLog.add('speak $lang');
      } catch (e) {
        debugLog.add('speak 오류: $e');
        onError?.call('$e');
      }
    }();
  }

  @override
  void stop() {
    _token++;
    _onDone = null;
    _tts.stop();
  }
}
