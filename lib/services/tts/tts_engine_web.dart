import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'tts_engine.dart';

TtsEngine createTtsEngine() => WebTtsEngine();

/// 웹: 브라우저 음성 기능을 직접 써요.
class WebTtsEngine implements TtsEngine {
  web.SpeechSynthesis get _synth => web.window.speechSynthesis;

  int _token = 0; // stop 후 늦게 오는 onend 무시용
  Timer? _keepAlive;

  List<web.SpeechSynthesisVoice> _voices() => _synth.getVoices().toDart;

  @override
  Future<void> warmUp() async {
    if (_voices().isNotEmpty) return;
    // 음성 목록이 늦게 오는 브라우저가 있어서 잠깐 기다려요.
    final done = Completer<void>();
    _synth.onvoiceschanged = ((web.Event _) {
      if (!done.isCompleted) done.complete();
    }).toJS;
    _synth.getVoices();
    await done.future.timeout(const Duration(seconds: 2), onTimeout: () {});
  }

  web.SpeechSynthesisVoice? _pick(String lang) {
    final voices = _voices();
    final want = lang.toLowerCase();
    String norm(String l) => l.toLowerCase().replaceAll('_', '-');
    // ① 정확히 같은 언어  ② 같은 언어 중 기기 안 음성 우선
    final exact = voices.where((v) => norm(v.lang) == want).toList();
    if (exact.isEmpty) return null;
    exact.sort((a, b) => (b.localService ? 1 : 0) - (a.localService ? 1 : 0));
    // 이름에 Google/Samantha/Daniel 등 자연스러운 음성이 있으면 우선
    for (final v in exact) {
      if (v.name.contains('Google')) return v;
    }
    return exact.first;
  }

  @override
  Future<bool> hasVoice(String lang) async {
    await warmUp();
    return _pick(lang) != null;
  }

  @override
  void speak(
    String text, {
    required String lang,
    required double speed,
    VoidCallback? onDone,
  }) {
    final token = ++_token;
    _synth.cancel();
    final u = web.SpeechSynthesisUtterance(text);
    u.lang = lang;
    final voice = _pick(lang);
    if (voice != null) u.voice = voice;
    u.rate = speed; // 웹은 1.0이 보통 빠르기
    u.onend = ((web.Event _) {
      _keepAlive?.cancel();
      if (token == _token) onDone?.call();
    }).toJS;
    u.onerror = ((web.Event _) {
      _keepAlive?.cancel();
    }).toJS;
    _synth.speak(u);

    // 크롬은 긴 문장을 15초쯤 읽다 멈추는 문제가 있어 살짝 깨워 줘요.
    _keepAlive?.cancel();
    _keepAlive = Timer.periodic(const Duration(seconds: 10), (t) {
      if (token != _token || !_synth.speaking) {
        t.cancel();
        return;
      }
      _synth.pause();
      _synth.resume();
    });
  }

  @override
  void stop() {
    _token++;
    _keepAlive?.cancel();
    _synth.cancel();
  }
}
