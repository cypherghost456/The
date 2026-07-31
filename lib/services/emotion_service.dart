class EmotionService {
  /// Detects emotion from text/voice tone
  String detectEmotion(String input) {
    final text = input.toLowerCase();
    if (text.contains('happy') || text.contains('great') || text.contains('good')) {
      return 'positive';
    } else if (text.contains('sad') || text.contains('bad') || text.contains('angry')) {
      return 'negative';
    }
    return 'neutral';
  }

  String getResponseStyle(String emotion) {
    switch (emotion) {
      case 'positive': return 'enthusiastic JARVIS';
      case 'negative': return 'supportive JARVIS';
      default: return 'calm JARVIS';
    }
  }
}
