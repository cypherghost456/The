import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/saved_skill.dart';

class SkillMemoryService {
  List<SavedSkill> _skills = [];
  bool _isLoaded = false;

  Future<File> get _localFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/skills_memory.jsonl');
  }

  Future<void> _loadSkills() async {
    if (_isLoaded) return;
    try {
      final file = await _localFile;
      if (!await file.exists()) {
        _isLoaded = true;
        return;
      }
      final lines = await file.readAsLines();
      _skills = lines
          .where((line) => line.trim().isNotEmpty)
          .map((line) => SavedSkill.fromJson(jsonDecode(line) as Map<String, dynamic>))
          .toList();
      _isLoaded = true;
    } catch (e) {
      print('Failed to load skills: $e');
    }
  }

  Future<void> _saveAllSkills() async {
    try {
      final file = await _localFile;
      final lines = _skills.map((s) => jsonEncode(s.toJson())).join('\n');
      await file.writeAsString(lines + (lines.isNotEmpty ? '\n' : ''));
    } catch (e) {
      print('Failed to save skills: $e');
    }
  }

  List<String> _extractKeywords(String text) {
    final stopWords = {'to', 'and', 'the', 'a', 'in', 'of', 'for', 'on', 'with', 'at', 'by', 'from', 'go', 'turn', 'open'};
    final words = text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), '').split(RegExp(r'\s+'));
    return words.where((w) => w.isNotEmpty && !stopWords.contains(w)).toList();
  }

  double _jaccardSimilarity(List<String> a, List<String> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    final setA = a.toSet();
    final setB = b.toSet();
    final intersection = setA.intersection(setB).length;
    final union = setA.union(setB).length;
    return intersection / union;
  }

  Future<SavedSkill?> findSkill(String taskGoal) async {
    await _loadSkills();
    if (_skills.isEmpty) return null;

    final queryKeywords = _extractKeywords(taskGoal);
    SavedSkill? bestMatch;
    double highestSim = 0.0;

    for (final skill in _skills) {
      final sim = _jaccardSimilarity(queryKeywords, skill.taskKeywords);
      if (sim > highestSim) {
        highestSim = sim;
        bestMatch = skill;
      }
    }

    if (highestSim > 0.6) {
      return bestMatch;
    }
    return null;
  }

  Future<void> saveSkill(String taskGoal, List<ActionStep> steps) async {
    await _loadSkills();
    
    final queryKeywords = _extractKeywords(taskGoal);
    for (final skill in _skills) {
      if (_jaccardSimilarity(queryKeywords, skill.taskKeywords) > 0.8) {
        skill.successCount++;
        skill.lastUsed = DateTime.now();
        if (steps.length < skill.steps.length) {
          skill.steps.clear();
          skill.steps.addAll(steps);
        }
        await _saveAllSkills();
        return;
      }
    }

    final newSkill = SavedSkill(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      task: taskGoal,
      taskKeywords: queryKeywords,
      successCount: 1,
      failCount: 0,
      lastUsed: DateTime.now(),
      steps: steps,
    );
    _skills.add(newSkill);
    await _saveAllSkills();
  }

  /// Returns the skills the user relies on most, ranked by a blend of
  /// reliability and usage, most-recent first among ties. Used to power
  /// the Quick Actions strip and the predictive suggestions engine.
  Future<List<SavedSkill>> getTopSkills({int limit = 5}) async {
    await _loadSkills();
    final reliable = _skills.where((s) => s.isReliable).toList();
    reliable.sort((a, b) {
      final scoreA = a.successCount - (a.failCount * 2);
      final scoreB = b.successCount - (b.failCount * 2);
      if (scoreB != scoreA) return scoreB.compareTo(scoreA);
      return b.lastUsed.compareTo(a.lastUsed);
    });
    return reliable.take(limit).toList();
  }

  Future<List<SavedSkill>> getAllSkills() async {
    await _loadSkills();
    return List.unmodifiable(_skills);
  }

  Future<void> recordFailure(String skillId) async {
    await _loadSkills();
    final index = _skills.indexWhere((s) => s.id == skillId);
    if (index != -1) {
      _skills[index].failCount++;
      await _saveAllSkills();
    }
  }

  /// Serializes every learned skill into a single portable JSON string,
  /// suitable for writing to a backup file or sharing to another device.
  Future<String> exportBackup() async {
    await _loadSkills();
    final payload = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'skills': _skills.map((s) => s.toJson()).toList(),
    };
    return jsonEncode(payload);
  }

  /// Restores skills from a backup produced by [exportBackup].
  /// When [merge] is true (default) existing skills are kept and only
  /// new/unseen tasks are added; when false the backup fully replaces
  /// what's currently stored.
  Future<int> importBackup(String jsonString, {bool merge = true}) async {
    await _loadSkills();
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic> || decoded['skills'] is! List) {
      throw const FormatException('Not a valid Agent Cypher skill backup.');
    }
    final imported = (decoded['skills'] as List)
        .map((s) => SavedSkill.fromJson(s as Map<String, dynamic>))
        .toList();

    if (!merge) {
      _skills = imported;
    } else {
      final existingIds = _skills.map((s) => s.id).toSet();
      for (final skill in imported) {
        if (!existingIds.contains(skill.id)) {
          _skills.add(skill);
        }
      }
    }
    await _saveAllSkills();
    return imported.length;
  }
}
