import '../models/chat_message.dart';
import '../models/saved_skill.dart';
import 'skill_memory_service.dart';

/// Suggests the user's next likely command.
///
/// Two signals are combined:
///  1. Learned skills (real tasks the agent has already completed reliably),
///     weighted by success rate and recency.
///  2. Time-of-day / weekday patterns mined from chat history, so a command
///     the user tends to run "every morning" or "every Monday" surfaces
///     without needing an exact keyword match.
class PredictiveEngine {
  final SkillMemoryService _skillMemory;

  PredictiveEngine({SkillMemoryService? skillMemory})
      : _skillMemory = skillMemory ?? SkillMemoryService();

  static const List<String> _fallbackSuggestions = [
    'Open WhatsApp',
    'Check today\'s weather',
    'Call Mom',
  ];

  /// Analyzes learned skills + recent history to suggest next actions.
  /// Always returns quickly (no network calls) so it's safe to call on
  /// every screen redraw.
  Future<List<String>> getSuggestions(
    List<ChatMessage> history, {
    int limit = 4,
  }) async {
    final suggestions = <String>[];

    // 1. Reliable, frequently-used skills first — these are proven to work
    // on this exact device/app setup.
    final topSkills = await _skillMemory.getTopSkills(limit: limit);
    for (final skill in topSkills) {
      suggestions.add(skill.task);
    }

    // 2. Time-aware pattern: has the user run something at roughly this
    // hour / on this weekday before? Surface it even without a keyword
    // match in the latest message.
    final now = DateTime.now();
    final timeMatch = _findTimeOfDayPattern(history, now);
    if (timeMatch != null && !suggestions.contains(timeMatch)) {
      suggestions.add(timeMatch);
    }

    // 3. Light keyword follow-up based on the very last message, useful
    // right after a task so the next logical step is one tap away.
    if (history.isNotEmpty) {
      final lastMsg = history.last.content.toLowerCase();
      for (final entry in _followUps.entries) {
        if (lastMsg.contains(entry.key)) {
          for (final suggestion in entry.value) {
            if (!suggestions.contains(suggestion)) suggestions.add(suggestion);
          }
          break;
        }
      }
    }

    if (suggestions.isEmpty) {
      return _fallbackSuggestions.take(limit).toList();
    }
    return suggestions.take(limit).toList();
  }

  static const Map<String, List<String>> _followUps = {
    'call': ['Check contacts', 'Open Phone app'],
    'weather': ['Open Browser', 'Set umbrella reminder'],
    'message': ['Mark as read', 'Reply to last message'],
    'alarm': ['Set another alarm', 'Check today\'s schedule'],
    'email': ['Check inbox', 'Archive old emails'],
  };

  /// Looks for a past user command that was issued within +/- 45 minutes
  /// of the current time on the same weekday, on at least two different
  /// days — a lightweight signal for "things you usually do around now".
  String? _findTimeOfDayPattern(List<ChatMessage> history, DateTime now) {
    if (history.length < 4) return null;

    final Map<String, int> matchesByTask = {};
    for (final msg in history) {
      if (!msg.isUser) continue;
      final sameWeekday = msg.timestamp.weekday == now.weekday;
      final minutesApart =
          (msg.timestamp.hour * 60 + msg.timestamp.minute) -
              (now.hour * 60 + now.minute);
      final withinWindow = minutesApart.abs() <= 45;
      if (sameWeekday && withinWindow) {
        final key = msg.content.trim();
        if (key.isEmpty) continue;
        matchesByTask[key] = (matchesByTask[key] ?? 0) + 1;
      }
    }

    if (matchesByTask.isEmpty) return null;
    final sorted = matchesByTask.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (sorted.first.value >= 2) {
      return sorted.first.key;
    }
    return null;
  }
}
