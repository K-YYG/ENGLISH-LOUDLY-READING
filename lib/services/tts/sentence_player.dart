import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../models/reading_record.dart';
import 'tts_service.dart';

/// 문장들을 원어민 음성으로 하나씩 이어서 읽어 주는 재생기
/// (문장 고치기 화면의 "다시 듣기", 재생 화면, 기록 화면에서 함께 써요)
class SentencePlayer {
  SentencePlayer._();

  static final instance = SentencePlayer._();

  /// 지금 읽는(또는 읽을) 문장 번호
  final index = ValueNotifier<int>(0);

  /// 읽는 중이면 true
  final playing = ValueNotifier<bool>(false);

  /// 마지막으로 난 음성 오류 (없으면 null)
  final lastError = ValueNotifier<String?>(null);

  /// 끝까지 읽으면 처음부터 다시 (플레이리스트 반복)
  final repeat = ValueNotifier<bool>(false);

  /// 플레이리스트일 때: 문장마다 몇 번째 낭독(파일)인지
  List<int> _groups = const [];

  /// 지금 읽는 문장이 몇 번째 낭독인지 (플레이리스트가 아니면 0)
  int get currentGroup =>
      _groups.isEmpty ? 0 : _groups[index.value.clamp(0, _groups.length - 1)];

  /// [group]번째 낭독이 시작하는 문장 번호
  int firstIndexOf(int group) {
    final i = _groups.indexOf(group);
    return i < 0 ? 0 : i;
  }

  List<String> _sentences = const [];
  NativeVoice _voice = NativeVoice.us;
  double _speed = 1.0;
  Timer? _gap;

  List<String> get sentences => _sentences;
  NativeVoice get voice => _voice;
  double get speed => _speed;

  /// 읽을 문장과 음성을 정해요. (읽고 있었다면 멈춰요)
  void load(
    List<String> sentences, {
    NativeVoice? voice,
    double? speed,
    List<int>? groups,
  }) {
    stop();
    _sentences = sentences;
    _groups = groups ?? const [];
    if (voice != null) _voice = voice;
    if (speed != null) _speed = speed;
    index.value = 0;
  }

  /// [from]번 문장부터 읽어요. 버튼을 누른 순간 바로 불러야 해요.
  void play([int? from]) {
    if (_sentences.isEmpty) return;
    final i = (from ?? index.value).clamp(0, _sentences.length - 1);
    index.value = i;
    playing.value = true;
    lastError.value = null;
    _speakCurrent();
  }

  void _speakCurrent() {
    _gap?.cancel();
    tts.speak(
      _sentences[index.value],
      lang: _voice.lang,
      speed: _speed,
      onDone: _next,
      onError: (e) {
        lastError.value = e;
        _gap?.cancel();
        playing.value = false;
      },
    );
  }

  void _next() {
    if (!playing.value) return;
    if (index.value >= _sentences.length - 1) {
      if (repeat.value) {
        index.value = 0; // 처음부터 다시
      } else {
        playing.value = false; // 끝까지 읽었어요
        return;
      }
    } else {
      index.value = index.value + 1;
    }
    // 문장 사이에 잠깐 쉬어요.
    _gap = Timer(const Duration(milliseconds: 350), () {
      if (playing.value) _speakCurrent();
    });
  }

  /// 일시정지: 지금 문장에서 멈추고, 다시 누르면 그 문장부터 읽어요.
  void pause() {
    _gap?.cancel();
    playing.value = false;
    tts.stop();
  }

  void stop() {
    pause();
  }

  void toggle() => playing.value ? pause() : play();

  void previous() {
    final i = (index.value - 1).clamp(0, _sentences.length - 1);
    playing.value ? play(i) : index.value = i;
  }

  void next() {
    final i = (index.value + 1).clamp(0, _sentences.length - 1);
    playing.value ? play(i) : index.value = i;
  }

  /// 음성·빠르기를 바꿔요. 읽는 중이면 지금 문장부터 새 음성으로.
  void setVoice(NativeVoice v) {
    _voice = v;
    if (playing.value) play();
  }

  void setSpeed(double s) {
    _speed = s;
    if (playing.value) play();
  }
}
