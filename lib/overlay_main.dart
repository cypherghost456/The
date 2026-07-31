import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'services/ai_service.dart';
import 'services/task_executor.dart';
import 'services/screen_automation_service.dart';
import 'services/app_launcher_service.dart';
import 'services/shizuku_service.dart';
import 'services/chat_history_service.dart';
import 'models/chat_message.dart';
import 'widgets/message_bubble.dart';
import 'widgets/cypher_orb.dart';

class OverlayApp extends StatefulWidget {
  const OverlayApp({super.key});

  @override
  State<OverlayApp> createState() => _OverlayAppState();
}

class _OverlayAppState extends State<OverlayApp> {
  bool _isExpanded = false;
  final TextEditingController _taskController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSent = false;
  bool _isListening = false;
  final stt.SpeechToText _speech = stt.SpeechToText();
  final List<ChatMessage> _messages = [];

  late final AiService _aiService;
  late final ScreenAutomationService _screenService;
  late final AppLauncherService _appLauncher;
  late final ShizukuService _shizukuService;
  late final Future<void> _servicesReady;
  StreamSubscription<dynamic>? _overlaySubscription;
  TaskExecutor? _executor;
  Future<void> _overlayHistoryWrite = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _speech.initialize();

    _aiService = AiService();
    _screenService = ScreenAutomationService();
    _appLauncher = AppLauncherService();
    _shizukuService = ShizukuService();
    _servicesReady = _initializeServices();
    _overlaySubscription = FlutterOverlayWindow.overlayListener.listen(
      _handleMainAppEvent,
    );

    // Welcome message
    _messages.add(
      ChatMessage(
        role: 'assistant',
        content:
            'Agent Cypher online. How can I assist you, Sumair?',
      ),
    );
  }

  @override
  void dispose() {
    _overlaySubscription?.cancel();
    _taskController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleMainAppEvent(dynamic event) {
    if (event is! String || !event.startsWith('OVERLAY_')) return;

    final separator = event.indexOf('|');
    final type = separator == -1 ? event : event.substring(0, separator);
    final message = separator == -1 ? '' : event.substring(separator + 1);

    if (type == 'OVERLAY_HISTORY') {
      try {
        final decoded = jsonDecode(utf8.decode(base64Decode(message))) as List;
        final history = decoded
            .map(
              (item) =>
                  ChatMessage.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList();
        if (!mounted) return;
        setState(() {
          _messages
            ..clear()
            ..addAll(history);
          _isSent = true;
          _scrollToBottom();
        });
      } catch (error) {
        log('Overlay history sync failed: $error');
      }
      return;
    }

    if (type == 'OVERLAY_RESET') {
      if (!mounted) return;
      setState(() {
        _isExpanded = false;
        _isSent = false;
      });
      return;
    }

    if (message.isEmpty || !mounted) return;
    setState(() {
      _isSent = type != 'OVERLAY_TASK_FINISHED';
      _messages.add(ChatMessage(role: 'assistant', content: message));
      _scrollToBottom();
    });
  }

  Future<void> _initializeServices() async {
    final intent = const AndroidIntent(
      action: 'com.sumair.agentcypher.REGISTER_BACKGROUND_CHANNELS',
      package: 'com.sumair.agentcypher',
    );
    try {
      await intent.sendBroadcast();
    } catch (e) {
      log("Broadcast error: $e");
    }

    await Future.delayed(const Duration(milliseconds: 150));
    await _aiService.init();
    try {
      await _shizukuService.checkAvailability();
    } catch (e) {
      log("Shizuku check error: $e");
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.position.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _persistOverlayMessage(ChatMessage message) {
    _overlayHistoryWrite = _overlayHistoryWrite
        .then((_) => ChatHistoryService.appendOverlayMessage(message.toJson()))
        .catchError((Object error) {
          log('Overlay history handoff failed: $error');
        });
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        if (result.finalResult) {
          setState(() {
            _isListening = false;
            _taskController.text = result.recognizedWords;
          });
          _sendTask(result.recognizedWords);
        }
      },
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.confirmation,
        partialResults: false,
      ),
    );
  }

  Future<void> _sendTask(String task) async {
    if (task.trim().isEmpty || _isSent) return;

    final userTask = task.trim();
    final userMessage = ChatMessage(role: 'user', content: userTask);
    setState(() {
      _isSent = true;
      _messages.add(userMessage);
      _scrollToBottom();
    });
    _persistOverlayMessage(userMessage);

    _taskController.clear();

    await _servicesReady;
    if (!await _screenService.waitUntilReady()) {
      if (mounted) {
        final errorMessage = ChatMessage(
          role: 'assistant',
          content: 'Accessibility service error. Please restart Agent Cypher.',
        );
        setState(() {
          _isSent = false;
          _messages.add(errorMessage);
          _scrollToBottom();
        });
        _persistOverlayMessage(errorMessage);
      }
      return;
    }

    try {
      _executor = TaskExecutor(
        aiService: _aiService,
        screenService: _screenService,
        appLauncher: _appLauncher,
        shizukuService: _shizukuService,
        onProgress: (msg) {
          if (mounted) {
            final progressMessage = ChatMessage(role: 'assistant', content: '⏳ $msg');
            setState(() {
              _messages.add(progressMessage);
              _scrollToBottom();
            });
            _persistOverlayMessage(progressMessage);
          }
        },
      );

      _executor!.executeTask(userTask).then((res) {
        if (mounted) {
          final resultMessage = ChatMessage(role: 'assistant', content: res);
          setState(() {
            _isSent = false;
            _messages.add(resultMessage);
            _scrollToBottom();
          });
          _persistOverlayMessage(resultMessage);
        }
      }).catchError((e) {
        if (mounted) {
          final errorMessage = ChatMessage(role: 'assistant', content: 'Task failed, Sumair.');
          setState(() {
            _isSent = false;
            _messages.add(errorMessage);
            _scrollToBottom();
          });
          _persistOverlayMessage(errorMessage);
        }
      });
    } catch (e) {
      if (mounted) {
        final errorMessage = ChatMessage(role: 'assistant', content: 'Error occurred.');
        setState(() {
          _isSent = false;
          _messages.add(errorMessage);
          _scrollToBottom();
        });
        _persistOverlayMessage(errorMessage);
      }
    }
  }

  OverlayPosition? _savedBubblePosition;

  Future<void> _toggleExpanded() async {
    if (!_isExpanded) {
      _savedBubblePosition = await FlutterOverlayWindow.getOverlayPosition();
      await FlutterOverlayWindow.moveOverlay(const OverlayPosition(10, 200));
      await FlutterOverlayWindow.resizeOverlay(320, 450, false);
      setState(() {
        _isExpanded = true;
      });
      _scrollToBottom();
    } else {
      await FlutterOverlayWindow.resizeOverlay(56, 56, true);
      if (_savedBubblePosition != null) {
        await FlutterOverlayWindow.moveOverlay(_savedBubblePosition!);
      }
      setState(() => _isExpanded = false);
    }
  }

  Future<void> _openMainApp() async {
    if (mounted) {
      setState(() {
        _isExpanded = false;
        _isSent = false;
      });
    }
    await _overlayHistoryWrite;
    const intent = AndroidIntent(
      action: 'android.intent.action.MAIN',
      category: 'android.intent.category.LAUNCHER',
      package: 'com.sumair.agentcypher',
      componentName: 'com.sumair.agentcypher.MainActivity',
      flags: <int>[
        Flag.FLAG_ACTIVITY_NEW_TASK,
        Flag.FLAG_ACTIVITY_REORDER_TO_FRONT,
      ],
    );
    await intent.launch();
    await FlutterOverlayWindow.closeOverlay();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Center(child: _buildContent()),
    );
  }

  Widget _buildContent() {
    if (!_isExpanded) {
      return GestureDetector(
        onTap: _toggleExpanded,
        child: CypherOrb(isListening: _isListening, isProcessing: _isSent),
      );
    }

    return OverflowBox(
      minWidth: 320,
      maxWidth: 320,
      minHeight: 450,
      maxHeight: 450,
      alignment: Alignment.center,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0D1B2A).withOpacity(0.98),
              const Color(0xFF1B263B).withOpacity(0.98),
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: const Color(0xFFE0E1DD).withOpacity(0.3),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: const Color(0xFFE0E1DD).withOpacity(0.1), width: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AGENT CYPHER',
                    style: TextStyle(
                      color: Color(0xFFE0E1DD),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.5,
                      fontSize: 13,
                      fontFamily: 'Georgia',
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.open_in_new, color: Colors.white70, size: 20),
                        onPressed: _openMainApp,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                        onPressed: _toggleExpanded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Chat Area
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return MessageBubble(message: msg);
                },
              ),
            ),
            // Input Area
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: const Color(0xFFE0E1DD).withOpacity(0.1), width: 0.5)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _taskController,
                      style: const TextStyle(color: Color(0xFFE0E1DD)),
                      decoration: InputDecoration(
                        hintText: 'Enter command...',
                        hintStyle: TextStyle(color: const Color(0xFFE0E1DD).withOpacity(0.3)),
                        border: InputBorder.none,
                      ),
                      onSubmitted: _sendTask,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: _isListening ? const Color(0xFF2D6A4F) : const Color(0xFFE0E1DD),
                    ),
                    onPressed: _toggleListening,
                  ),
                  IconButton(
                    icon: const Icon(Icons.send, color: Color(0xFFE0E1DD)),
                    onPressed: () => _sendTask(_taskController.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
