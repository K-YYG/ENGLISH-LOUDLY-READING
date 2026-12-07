import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/reading_record.dart';
import '../models/word.dart';

/// 휴대폰(웹은 브라우저)에 낭독 기록과 단어장을 저장해요.
/// 서버로 보내지 않아요. 앱을 지우거나 브라우저 기록을 지우면 함께 지워져요.
class AppStore {
  AppStore._();

  static final instance = AppStore._();

  static const _recordsKey = 'records_v1';
  static const _wordsKey = 'words_v1';

  /// 낭독 기록 (최근 것부터)
  final records = ValueNotifier<List<ReadingRecord>>(const []);

  /// 단어장 (최근에 넣은 것부터)
  final words = ValueNotifier<List<Word>>(const []);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final r = prefs.getString(_recordsKey);
      if (r != null) {
        final list = (jsonDecode(r) as List)
            .map((e) => ReadingRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        list.sort((a, b) => b.date.compareTo(a.date));
        records.value = list;
      }
      final w = prefs.getString(_wordsKey);
      if (w != null) {
        words.value = (jsonDecode(w) as List)
            .map((e) => Word.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {
      // 저장된 내용을 읽지 못하면 빈 상태로 시작해요.
    }
  }

  // ---------- 낭독 기록 ----------

  /// 새 기록을 넣거나, 같은 id가 있으면 바꿔요.
  Future<void> saveRecord(ReadingRecord record) async {
    final list = [...records.value];
    final i = list.indexWhere((r) => r.id == record.id);
    if (i >= 0) {
      list[i] = record;
    } else {
      list.insert(0, record);
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    records.value = list;
    await _saveRecords();
  }

  Future<void> deleteRecord(String id) async {
    records.value = records.value.where((r) => r.id != id).toList();
    await _saveRecords();
  }

  ReadingRecord? recordById(String id) {
    for (final r in records.value) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<void> _saveRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recordsKey,
        jsonEncode(records.value.map((r) => r.toJson()).toList()),
      );
    } catch (_) {}
  }

  // ---------- 단어장 ----------

  /// 같은 단어가 이미 있으면 false
  Future<bool> addWord(Word word) async {
    final exists = words.value.any(
      (w) => w.text.toLowerCase() == word.text.toLowerCase(),
    );
    if (exists) return false;
    words.value = [word, ...words.value];
    await _saveWords();
    return true;
  }

  Future<void> toggleReviewed(Word word) async {
    word.reviewed = !word.reviewed;
    words.value = [...words.value];
    await _saveWords();
  }

  Future<void> deleteWord(Word word) async {
    words.value = words.value.where((w) => !identical(w, word)).toList();
    await _saveWords();
  }

  Future<void> _saveWords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _wordsKey,
        jsonEncode(words.value.map((w) => w.toJson()).toList()),
      );
    } catch (_) {}
  }
}
