import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class AgentNotification {
  final String title;
  final String message;
  final DateTime timestamp;
  final String status; // 'Planning', 'In Progress', 'Completed', 'Failed'
  final double progress; // 0.0 to 1.0

  AgentNotification({
    required this.title,
    required this.message,
    required this.timestamp,
    this.status = 'In Progress',
    this.progress = 0.0,
  });
}

class NotificationService extends ChangeNotifier {
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final List<AgentNotification> _history = [];
  AgentNotification? _activeTask;
  bool _initialized = false;
  bool _isCancelled = false;

  List<AgentNotification> get history => _history;
  AgentNotification? get activeTask => _activeTask;
  bool get isCancelled => _isCancelled;

  void cancelActiveTask() {
    _isCancelled = true;
    if (_activeTask != null) {
      updateTaskProgress(_activeTask!.title, 'Task Cancelled by User', status: 'Failed', progress: 0.0);
    }
    notifyListeners();
  }

  void resetCancellation() {
    _isCancelled = false;
  }

  Future<void> init() async {
    if (_initialized) return;
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _notifications.initialize(initSettings);
    _initialized = true;
  }

  Future<void> requestPermission() async {
    await _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }

  void updateTaskProgress(String title, String message, {String status = 'In Progress', double progress = 0.0}) {
    _activeTask = AgentNotification(
      title: title,
      message: message,
      timestamp: DateTime.now(),
      status: status,
      progress: progress,
    );
    
    if (status == 'Completed' || status == 'Failed') {
      _history.insert(0, _activeTask!);
      _activeTask = null;
    }
    
    notifyListeners();
    _showNotification(title, message);
  }

  Future<void> _showNotification(String title, String message) async {
    const androidDetails = AndroidNotificationDetails(
      'agent_tasks',
      'Agent Tasks',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _notifications.show(0, title, message, details);
  }

  Future<void> showTaskCompleteNotification(String title, String body) async {
    updateTaskProgress(title, body, status: 'Completed', progress: 1.0);
  }

  Future<void> showPersistentAssistantNotification() async {
    if (!_initialized) await init();
    const androidDetails = AndroidNotificationDetails(
      'persistent_assistant_channel',
      'Agent Cypher Active',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
    );
    const details = NotificationDetails(android: androidDetails);
    await _notifications.show(999, 'Agent Cypher is active', 'Tap to command', details);
  }

  void clearHistory() {
    _history.clear();
    notifyListeners();
  }
}
