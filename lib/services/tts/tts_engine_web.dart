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

  /// 지금 읽는 문장. 브라우저가 중간에 치워 버리면(가비지 수집)
  /// 끝났다는 신호(onend)가 안 와서 다음 문장으로 못 넘어가요. 그래서 붙잡아 둬요.
  // ignore: unused_field
  web.SpeechSynthesisUtterance? _current;
  Timer? _delayed;

  @override
  final List<String> debugLog = [];
  DateTime? _logStart;

  void _log(String m) {
    final start = _logStart ??= DateTime.now();
    final t = DateTime.now().difference(start).inMilliseconds / 1000;
    debugLog.add('${t.toStringAsFixed(1)}s $m');
    if (debugLog.length > 60) debugLog.removeAt(0);
  }

  /// 휴대폰 브라우저인지 (pause/resume 꼼수는 휴대폰에서 소리를 끊어 버려요)
  bool get _isMobile {
    final ua = web.window.navigator.userAgent;
    return ua.contains('Android') ||
        ua.contains('iPhone') ||
        ua.contains('iPad') ||
        ua.contains('Mobile');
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
    _delayed?.cancel();
    _keepAlive?.cancel();

    final u = web.SpeechSynthesisUtterance(text);
    u.lang = lang;
    final voice = _pick(lang);
    if (voice != null) u.voice = voice;
    u.rate = speed; // 웹은 1.0이 보통 빠르기
    u.volume = 1;
    u.onstart = ((web.Event _) => _log('소리 시작')).toJS;
    u.onend = ((web.Event _) {
      _log('소리 끝');
      _keepAlive?.cancel();
      if (token == _token) onDone?.call();
    }).toJS;
    u.onerror = ((web.SpeechSynthesisErrorEvent e) {
      _log('오류: ${e.error}');
      _keepAlive?.cancel();
      // 다른 문장을 읽느라 끊긴 것(interrupted/canceled)은 오류가 아니에요.
      if (token == _token &&
          e.error != 'interrupted' &&
          e.error != 'canceled') {
        onError?.call(e.error);
      }
    }).toJS;
    _current = u;

    final busy = _synth.speaking || _synth.pending;
    _log(
      'speak $lang 음성=${voice?.name ?? "기본"} 음성수=${_voices().length} '
      '읽는중=$busy',
    );
    if (busy) {
      // 크롬은 cancel 바로 뒤의 speak를 무시하는 문제가 있어 잠깐 쉬고 읽어요.
      _synth.cancel();
      _delayed = Timer(const Duration(milliseconds: 120), () {
        if (token == _token) _synth.speak(u);
      });
    } else {
      // 아무것도 안 읽고 있으면 누른 순간 바로 읽어요 (사파리 규칙).
      if (_synth.paused) _synth.resume();
      _synth.speak(u);
    }

    // 컴퓨터 크롬은 긴 문장을 15초쯤 읽다 멈춰서 살짝 깨워 줘요. (휴대폰은 안 함)
    if (!_isMobile) {
      _keepAlive = Timer.periodic(const Duration(seconds: 10), (t) {
        if (token != _token || !_synth.speaking) {
          t.cancel();
          return;
        }
        _synth.pause();
        _synth.resume();
      });
    }
  }

  @override
  void stop() {
    _token++;
    _delayed?.cancel();
    _keepAlive?.cancel();
    if (_synth.speaking || _synth.pending) _synth.cancel();
    _current = null;
  }
}
