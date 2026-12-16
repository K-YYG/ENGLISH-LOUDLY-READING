import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/project.dart';
import '../models/reading_record.dart';
import '../models/word.dart';

/// 휴대폰(웹은 브라우저)에 낭독 기록과 단어장을 저장해요.
/// 서버로 보내지 않아요. 앱을 지우거나 브라우저 기록을 지우면 함께 지워져요.
class AppStore {
  AppStore._();

  static final instance = AppStore._();

  static const _recordsKey = 'records_v1';
  static const _wordsKey = 'words_v1';
  static const _projectsKey = 'projects_v1';

  /// 프로젝트(폴더) 목록 (최근에 만든 것부터)
  final projects = ValueNotifier<List<Project>>(const []);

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
      final p = prefs.getString(_projectsKey);
      if (p != null) {
        projects.value = (jsonDecode(p) as List)
            .map((e) => Project.fromJson(Map<String, dynamic>.from(e)))
            .toList();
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

  // ---------- 프로젝트(폴더) ----------

  Project? projectById(String? id) {
    if (id == null) return null;
    for (final p in projects.value) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// 새 프로젝트를 만들어요. 같은 이름이 있으면 그 프로젝트를 돌려줘요.
  Future<Project> addProject(String name) async {
    final trimmed = name.trim();
    for (final p in projects.value) {
      if (p.name == trimmed) return p;
    }
    final now = DateTime.now();
    final project = Project(
      id: 'p${now.microsecondsSinceEpoch}',
      name: trimmed,
      created: now,
    );
    projects.value = [project, ...projects.value];
    await _saveProjects();
    return project;
  }

  /// 프로젝트를 지워요. 안에 있던 낭독 기록은 지우지 않고 "프로젝트 없음"이 돼요.
  Future<void> deleteProject(String id) async {
    projects.value = projects.value.where((p) => p.id != id).toList();
    records.value = [
      for (final r in records.value)
        r.projectId == id ? r.copyWith(clearProject: true) : r,
    ];
    await _saveProjects();
    await _saveRecords();
  }

  /// 프로젝트 안의 낭독 (녹음한 순서대로, 오래된 것부터)
  List<ReadingRecord> recordsIn(String projectId) {
    final list = records.value.where((r) => r.projectId == projectId).toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<void> _saveProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _projectsKey,
        jsonEncode(projects.value.map((p) => p.toJson()).toList()),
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
