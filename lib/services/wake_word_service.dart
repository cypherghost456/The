import 'package:flutter/services.dart';
import 'dart:async';

class WakeWordService {
  static const _channel = MethodChannel('com.agentcypher/wakeword');
  static const _eventChannel = EventChannel('com.agentcypher/wakeword_events');
  
  StreamSubscription? _subscription;
  final _controller = StreamController<String>.broadcast();

  Stream<String> get onWakeWordDetected => _controller.stream;

  Future<void> init() async {
    _subscription = _eventChannel.receiveBroadcastStream().listen((event) {
      if (event is Map) {
        final phrase = event['phrase'] as String;
        _controller.add(phrase);
      }
    });
  }

  Future<bool> startListening({String? model}) async {
    try {
      return await _channel.invokeMethod('startListening', {
        'model': model ?? 'flutter_assets/assets/models/hey_lookdeep.dm',
      });
    } on PlatformException catch (e) {
      print('Failed to start wake word listening: ${e.message}');
      return false;
    }
  }

  Future<bool> stopListening() async {
    try {
      return await _channel.invokeMethod('stopListening');
    } on PlatformException catch (e) {
      print('Failed to stop wake word listening: ${e.message}');
      return false;
    }
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
