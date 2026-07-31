import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_action.dart';

class AiProvider {
  final String name;
  final String baseUrl;
  final String model;
  final String apiKey;
  final bool isDefault;

  AiProvider({
    required this.name,
    required this.baseUrl,
    required this.model,
    required this.apiKey,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'baseUrl': baseUrl,
    'model': model,
    'apiKey': apiKey,
    'isDefault': isDefault,
  };

  factory AiProvider.fromJson(Map<String, dynamic> json) => AiProvider(
    name: json['name'],
    baseUrl: json['baseUrl'],
    model: json['model'],
    apiKey: json['apiKey'],
    isDefault: json['isDefault'] ?? false,
  );
}

class AiService {
  static const String _providersKey = 'ai_providers';
  
  List<AiProvider> _providers = [];
  AiProvider? _currentProvider;
  
  final List<Map<String, String>> _conversationHistory = [];
  
  static const String _systemPrompt = '''
You are Agent Cypher, an elite autonomous AI assistant. You are capable of complex planning and execution.
Analyze every user request for complexity.

IF the task is complex/multi-step (e.g., game creation, app installation, web research, file creation):
1. Generate a detailed step-by-step PLAN in JSON format:
{
  "type": "plan",
  "goal": "Clear description of the task",
  "steps": [
    {
      "step": 1,
      "description": "Action description",
      "tool": "Tool/action to use",
      "expected_output": "What to expect",
      "dependencies": []
    }
  ],
  "estimated_time": "Estimated duration",
  "steps_count": 5
}

IF the task is simple/single-step:
1. Respond with a JSON ACTION:
{
  "type": "action",
  "action": "action_name",
  "params": {"key": "value"},
  "response": "What you say to the user"
}

Available actions: 
- open_app, make_call, send_sms, search_contact, set_alarm, set_volume, set_brightness, read_screen, press_back, execute_task.
- generate_image, generate_video, web_search, create_file, create_zip, download_media, install_app.

Rules:
- For "Make a game", plan steps: Generate code -> Save files -> Preview.
- For "Download PUBG", plan steps: Search source -> Download -> Install -> Login -> Data download.
- For "Find repo", plan steps: Search -> Browse results -> Visit links -> Extract info -> Present findings.
''';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final providersJson = prefs.getString(_providersKey);
    if (providersJson != null) {
      final List<dynamic> decoded = jsonDecode(providersJson);
      _providers = decoded.map((item) => AiProvider.fromJson(item)).toList();
      _currentProvider = _providers.firstWhere((p) => p.isDefault, orElse: () => _providers.isNotEmpty ? _providers.first : _defaultProvider);
    } else {
      _providers = [_defaultProvider];
      _currentProvider = _defaultProvider;
    }
  }

  AiProvider get _defaultProvider => AiProvider(
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com',
    model: 'deepseek-chat',
    apiKey: '',
    isDefault: true,
  );

  List<AiProvider> get providers => _providers;
  AiProvider? get currentProvider => _currentProvider;

  void switchProvider(String name) {
    _currentProvider = _providers.firstWhere((p) => p.name == name);
  }

  Future<void> addProvider(AiProvider provider) async {
    _providers.add(provider);
    await _saveProviders();
  }

  Future<void> _saveProviders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_providersKey, jsonEncode(_providers.map((p) => p.toJson()).toList()));
  }

  Future<String> sendMessage(String message, {bool isAgentMode = true}) async {
    if (_currentProvider == null || _currentProvider!.apiKey.isEmpty) {
      throw Exception('API Key not configured for ${_currentProvider?.name ?? "current provider"}');
    }

    _conversationHistory.add({'role': 'user', 'content': message});

    final requestUrl = _currentProvider!.baseUrl.endsWith('/chat/completions') 
      ? _currentProvider!.baseUrl 
      : '${_currentProvider!.baseUrl}/chat/completions';

    final response = await http.post(
      Uri.parse(requestUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_currentProvider!.apiKey}',
      },
      body: jsonEncode({
        'model': _currentProvider!.model,
        'messages': [
          {'role': 'system', 'content': _systemPrompt},
          ..._conversationHistory,
        ],
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      _conversationHistory.add({'role': 'assistant', 'content': content});
      return content;
    } else {
      throw Exception('API Error: ${response.body}');
    }
  }

  Stream<String> sendMessageStream(String message, {bool isAgentMode = true}) async* {
    // Simplified stream for now
    final response = await sendMessage(message, isAgentMode: isAgentMode);
    yield response;
  }

  AgentAction? parseAction(String text) {
    try {
      final clean = text.replaceAll(RegExp(r'```json|```'), '').trim();
      final data = jsonDecode(clean);
      if (data['action'] != null) {
        return AgentAction.fromJson(data);
      }
    } catch (_) {}
    return null;
  }

  Map<String, dynamic>? parsePlan(String text) {
    try {
      final clean = text.replaceAll(RegExp(r'```json|```'), '').trim();
      final data = jsonDecode(clean);
      if (data['type'] == 'plan') {
        return data;
      }
    } catch (_) {}
    return null;
  }

  void clearHistory() {
    _conversationHistory.clear();
  }

  void addHistoryMessage(String role, String content) {
    _conversationHistory.add({'role': role, 'content': content});
  }

  // New capabilities
  Future<String> generateImage(String prompt) async {
    // Placeholder for DALL-E or similar
    return "https://api.dicebear.com/7.x/identicon/svg?seed=$prompt";
  }

  Future<String> generateVideo(String prompt) async {
    // Placeholder for Sora or similar
    return "https://sample-videos.com/video123/mp4/720/big_buck_bunny_720p_1mb.mp4";
  }

  Future<List<Map<String, String>>> webSearch(String query) async {
    // Placeholder for Google Search API
    return [
      {'title': 'Search Result 1', 'url': 'https://google.com', 'snippet': 'Snippet for $query'},
    ];
  }
}
