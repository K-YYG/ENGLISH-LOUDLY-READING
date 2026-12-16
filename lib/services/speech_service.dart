import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// 음성 인식 준비 결과
enum SpeechSetup {
  ready, // 사용 가능
  unavailable, // 이 기기·브라우저에서 음성 인식을 쓸 수 없음
  denied, // 마이크 허락을 받지 못함
}

/// 영어 음성 인식 도우미
///
/// ● 녹음 파일에 대해 (지침 7번)
///   이 기능은 소리를 파일로 저장하지 않아요. 휴대폰·브라우저의 음성 인식
///   기능에 소리를 바로 보내고 글자만 돌려받아요. 그래서 지울 임시 녹음
///   파일이 생기지 않아요. 중단·오류·앱 나가기 때는 [cancel]로 듣기를
///   바로 멈춰요.
///
/// ● 30초 동안 이어 듣기
///   안드로이드는 말이 잠깐 멈추면 몇 초 만에 인식을 끝내 버려요.
///   그래서 30초가 지나기 전에 끝나면, 그때까지 들은 문장을 모아 두고
///   자동으로 다시 듣기 시작해요.
class SpeechService {
  SpeechService._();

  /// 앱 전체에서 하나만 써요. 음성 인식 플러그인은 처음 준비할 때 받은
  /// 신호 함수만 기억해서, 화면마다 따로 만들면 두 번째 화면은 결과를 못 받아요.
  /// 그래서 하나를 같이 쓰고, 쓰는 화면이 [onTextChanged] 등을 바꿔 끼워요.
  static final instance = SpeechService._();

  final SpeechToText _stt = SpeechToText();

  /// [start]에서 stopOnPause를 켰을 때, 말이 멈춰 저절로 끝나면 불러요.
  ValueChanged<List<String>>? onAutoEnd;
  bool _stopOnPause = false;

  /// 지금까지 인식된 문장 조각이 바뀔 때마다 불러요 (화면에 실시간 표시용)
  ValueChanged<List<String>>? onTextChanged;

  /// 낭독 도중 마이크 허락이 거절되는 등 더 들을 수 없을 때 불러요
  ValueChanged<SpeechSetup>? onFatalError;

  /// 진단 기록: 음성 인식이 보낸 신호를 시간 순서대로 남겨요.
  /// (실제 기기에서 문제가 생겼을 때 원인을 찾기 위한 것)
  final List<String> debugLog = [];
  DateTime? _logStart;

  void _log(String msg) {
    final start = _logStart ??= DateTime.now();
    final ms = DateTime.now().difference(start).inMilliseconds;
    debugLog.add('${(ms / 1000).toStringAsFixed(1)}s $msg');
    if (debugLog.length > 80) debugLog.removeAt(0);
  }

  bool _initialized = false;
  bool _wantListening = false; // 30초가 끝나기 전까지 true
  DateTime? _deadline;
  int _session = 0; // 다시 듣기를 시작할 때마다 1씩 늘어요
  final List<String> _segments = []; // 끝난 조각들
  String _current = ''; // 지금 듣고 있는 조각
  Completer<void>? _doneWaiter;

  /// 영어 인식 언어 (웹은 en-US, 휴대폰은 en_US 형식)
  static String get _locale => kIsWeb ? 'en-US' : 'en_US';

  /// 음성 인식이 준비됐는지 (준비돼 있어야 누른 순간 바로 녹음할 수 있어요)
  bool get isReady => _initialized;

  /// 지금까지 인식된 문장 조각 전체
  List<String> get segments => [
    ..._segments,
    if (_current.trim().isNotEmpty) _current.trim(),
  ];

  /// 음성 인식을 준비해요. 처음 부를 때 마이크 허락 창이 떠요.
  Future<SpeechSetup> init() async {
    if (_initialized) {
      _log('init: 이미 준비됨');
      return SpeechSetup.ready;
    }
    _log('init 시작 (web=$kIsWeb)');
    try {
      _initialized = await _stt.initialize(
        onError: _onError,
        onStatus: _onStatus,
        finalTimeout: const Duration(milliseconds: 1500),
      );
    } catch (e) {
      _log('init 예외: $e');
      _initialized = false;
    }
    _log('init 결과: $_initialized');
    if (_initialized) return SpeechSetup.ready;
    try {
      final permitted = await _stt.hasPermission;
      return permitted ? SpeechSetup.unavailable : SpeechSetup.denied;
    } catch (_) {
      return SpeechSetup.unavailable;
    }
  }

  /// [total] 동안 듣기 시작해요.
  /// 진단 기록을 비우고 새로 시작해요 (낭독 한 번마다).
  void resetLog() {
    debugLog.clear();
    _logStart = DateTime.now();
  }

  /// [stopOnPause]: 문장 하나 다시 녹음할 때처럼, 말이 멈추면 이어 듣지 않고 끝내요.
  Future<void> start(Duration total, {bool stopOnPause = false}) async {
    _stopOnPause = stopOnPause;
    _log('start ${total.inSeconds}초, locale=$_locale, 멈추면끝=$stopOnPause');
    _segments.clear();
    _current = '';
    _wantListening = true;
    _deadline = DateTime.now().add(total);
    onTextChanged?.call(segments);
    await _listen();
  }

  Future<void> _listen() async {
    final deadline = _deadline;
    if (!_wantListening || deadline == null) return;
    final remaining = deadline.difference(DateTime.now());
    if (remaining < const Duration(milliseconds: 800)) return;

    final session = ++_session;
    _log('listen #$session (남은 ${remaining.inSeconds}초)');
    _current = '';
    try {
      await _stt.listen(
        onResult: (SpeechRecognitionResult r) {
          if (session != _session) return; // 지난 조각의 늦은 결과는 무시
          _log(
            '결과 #$session ${r.finalResult ? "final" : "partial"} '
            '${r.recognizedWords.length}자',
          );
          _current = r.recognizedWords;
          onTextChanged?.call(segments);
        },
        listenOptions: SpeechListenOptions(
          localeId: _locale,
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          autoPunctuation: true,
          listenFor: remaining,
          pauseFor: remaining,
        ),
      );
    } catch (e) {
      _log('listen 예외: $e');
      // 잠깐 실패하면 상태 알림(done)에서 다시 시도해요.
    }
  }

  /// 지금 조각을 끝난 조각 목록에 옮겨요.
  void _commitCurrent() {
    final t = _current.trim();
    if (t.isNotEmpty) _segments.add(t);
    _current = '';
  }

  void _onStatus(String status) {
    _log('상태: $status');
    final done = status == SpeechToText.doneStatus || status == 'doneNoResult';
    final stopped = status == SpeechToText.notListeningStatus;

    if (!_wantListening) {
      // "중단하기"/30초 끝: 마지막 결과(done)가 오면 기다림을 끝내요.
      if (done) {
        _doneWaiter?.complete();
        _doneWaiter = null;
      }
      return;
    }

    // 30초 전에 인식이 저절로 끝났어요 (말이 잠깐 멈춤 등).
    // 웹에서는 done이 오지 않을 때도 있어서 notListening도 함께 살펴요.
    if (done || stopped) {
      final session = _session;
      // 마지막 결과가 도착할 시간을 조금 준 뒤 이어서 들어요.
      Future.delayed(Duration(milliseconds: done ? 150 : 600), () {
        if (!_wantListening || session != _session || _stt.isListening) {
          return; // 이미 다시 듣는 중이거나 끝났어요.
        }
        _commitCurrent();
        onTextChanged?.call(segments);
        if (_stopOnPause && _segments.isNotEmpty) {
          // 문장 하나 다시 녹음: 말이 끝났으니 여기서 마쳐요.
          _wantListening = false;
          _log('말이 멈춰서 끝냄');
          onAutoEnd?.call(List.of(_segments));
          return;
        }
        _listen();
      });
    }
  }

  void _onError(SpeechRecognitionError e) {
    _log('오류: ${e.errorMsg} (permanent=${e.permanent})');
    final msg = e.errorMsg.toLowerCase();
    final denied =
        msg.contains('permission') ||
        msg.contains('not-allowed') ||
        msg.contains('service-not-allowed') ||
        msg.contains('insufficient');
    if (denied) {
      _wantListening = false;
      onFatalError?.call(SpeechSetup.denied);
    }
    // 그 밖의 오류(말이 없음, 시간 초과 등)는 done 알림 뒤 다시 듣기로 이어가요.
  }

  /// 30초가 끝나거나 "중단하기"를 눌렀을 때: 마지막 결과까지 받고 돌려줘요.
  Future<List<String>> finish() async {
    _log('finish (isListening=${_stt.isListening})');
    _wantListening = false;
    // isListening이 false여도(브라우저가 "듣는 중" 신호를 아직 안 보냈을 때)
    // 인식기가 켜져 있을 수 있어서 항상 멈춰요.
    _doneWaiter = Completer<void>();
    try {
      await _stt.stop();
    } catch (e) {
      _log('stop 예외: $e');
    }
    // 마지막 결과가 올 때까지 최대 2초 기다려요.
    await _doneWaiter?.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () => _log('마지막 결과 기다림 시간 초과'),
    );
    _doneWaiter = null;
    _commitCurrent();
    return List.of(_segments);
  }

  /// 결과 없이 바로 멈춰요 (앱을 나가거나 화면을 떠날 때).
  Future<void> cancel() async {
    _wantListening = false;
    _session++;
    _segments.clear();
    _current = '';
    try {
      await _stt.cancel();
    } catch (_) {}
  }

  /// 인식된 조각들을 문장 단위로 나눠요.
  /// 마침표·물음표·느낌표가 있으면 거기서 나누고, 없으면 조각 그대로 써요.
  static List<String> toSentences(List<String> segments) {
    final out = <String>[];
    for (final seg in segments) {
      final parts = seg
          .split(RegExp(r'(?<=[.!?])\s+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      for (final p in parts) {
        out.add(p[0].toUpperCase() + p.substring(1));
      }
    }
    return out;
  }
}
