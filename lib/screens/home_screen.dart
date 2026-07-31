import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/chat_message.dart';
import '../services/ai_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/action_handler.dart';
import '../widgets/message_bubble.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  Map<String, dynamic>? _currentPlan;

  @override
  void initState() {
    super.initState();
    _scrollToBottom();
    _setupWakeWord();
  }

  void _setupWakeWord() {
    context.read<WakeWordService>().onWakeWordDetected.listen((phrase) {
      // Trigger voice recognition or assistant
      _messages.add(ChatMessage(role: 'assistant', content: 'Yo! I heard you. How can I help?'));
      // You could also call a voice recognition method here
      setState(() {});
    });
  }

  void _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(role: 'user', content: text));
      _isLoading = true;
    });

    try {
      final aiService = context.read<AiService>();
      final response = await aiService.sendMessage(text);
      
      final plan = aiService.parsePlan(response);
      if (plan != null) {
        setState(() => _currentPlan = plan);
      } else {
        setState(() {
          _messages.add(ChatMessage(role: 'assistant', content: response));
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(role: 'assistant', content: 'Error: $e'));
      });
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.user;

    return Scaffold(
      body: Row(
        children: [
          // LEFT SIDEBAR
          Container(
            width: 250,
            color: Theme.of(context).colorScheme.surface.withOpacity(0.8),
            child: Column(
              children: [
                const SizedBox(height: 40),
                // User Profile
                CircleAvatar(
                  radius: 40,
                  backgroundImage: NetworkImage(user?.avatarUrl ?? ''),
                ),
                const SizedBox(height: 10),
                Text(user?.name ?? 'Guest', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                const Divider(),
                // Quick Actions
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('New Task'),
                  onTap: () {},
                ),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Task History'),
                  onTap: () {},
                ),
                const Spacer(),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Logout'),
                  onTap: () => auth.logout(),
                ),
              ],
            ),
          ),
          
          // CENTER (Main Area)
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: _currentPlan != null 
                    ? _buildPlanView()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) => MessageBubble(message: _messages[index]),
                      ),
                ),
                // Input Area
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          decoration: const InputDecoration(
                            hintText: 'Enter command...',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: _sendMessage,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: () => _sendMessage(_textController.text),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // RIGHT SIDEBAR
          Container(
            width: 280,
            color: Theme.of(context).colorScheme.surface.withOpacity(0.9),
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text('LIVE NOTIFICATIONS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 12)),
                ),
                const Divider(height: 1),
                
                // Active Task Section
                Consumer<NotificationService>(
                  builder: (context, ns, _) {
                    final active = ns.activeTask;
                    if (active == null) return const SizedBox.shrink();
                    
                    return Container(
                      margin: const EdgeInsets.all(12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.sync, size: 16),
                              const SizedBox(width: 8),
                              Expanded(child: Text(active.status, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                              IconButton(
                                icon: const Icon(Icons.cancel, size: 18, color: Colors.red),
                                onPressed: () => ns.cancelActiveTask(),
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(active.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(active.message, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: active.progress,
                            backgroundColor: Colors.grey.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('HISTORY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                  ),
                ),
                
                Expanded(
                  child: Consumer<NotificationService>(
                    builder: (context, ns, _) => ListView.builder(
                      itemCount: ns.history.length,
                      itemBuilder: (context, index) {
                        final item = ns.history[index];
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            item.status == 'Completed' ? Icons.check_circle : Icons.error,
                            color: item.status == 'Completed' ? Colors.green : Colors.red,
                            size: 16,
                          ),
                          title: Text(item.title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          subtitle: Text(item.message, style: const TextStyle(fontSize: 10)),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        height: 50,
        color: Theme.of(context).primaryColor,
        child: const Center(child: Text('Status: Idle', style: TextStyle(color: Colors.white))),
      ),
    );
  }

  Widget _buildPlanView() {
    final steps = _currentPlan!['steps'] as List;
    final goal = _currentPlan!['goal'] ?? 'Complex Task';
    final estimatedTime = _currentPlan!['estimated_time'] ?? 'Unknown';

    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.assignment, color: Theme.of(context).primaryColor, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TASK PLAN READY', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2)),
                    Text(goal, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildInfoChip(Icons.timer, estimatedTime),
              const SizedBox(width: 12),
              _buildInfoChip(Icons.list, '${steps.length} Steps'),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView.separated(
              itemCount: steps.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final step = steps[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.1)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: Theme.of(context).primaryColor,
                        child: Text('${step['step']}', style: const TextStyle(fontSize: 12, color: Colors.white)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(step['description'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('Tool: ${step['tool']}', style: TextStyle(fontSize: 12, color: Theme.of(context).primaryColor.withOpacity(0.7))),
                            if (step['expected_output'] != null)
                              Text('Expected: ${step['expected_output']}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _currentPlan = null),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('CANCEL'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: _executePlan,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('PROCEED'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Theme.of(context).primaryColor),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
        ],
      ),
    );
  }

  void _executePlan() async {
    final plan = _currentPlan;
    final notificationService = context.read<NotificationService>();
    notificationService.resetCancellation();

    setState(() {
      _currentPlan = null;
      _isLoading = true;
    });

    final steps = plan!['steps'] as List;
    bool taskFailed = false;

    for (var i = 0; i < steps.length; i++) {
      if (notificationService.isCancelled) {
        taskFailed = true;
        break;
      }

      final step = steps[i];
      notificationService.updateTaskProgress(
        plan['goal'],
        step['description'],
        status: 'Executing Step ${i + 1}/${steps.length}',
        progress: (i + 1) / steps.length,
      );
      
      try {
        // Here we would call the actual tool execution
        // For now, we simulate with a delay
        await Future.delayed(const Duration(seconds: 2));
        
        if (mounted) {
          setState(() {
            _messages.add(ChatMessage(role: 'assistant', content: '✅ Completed: ${step['description']}'));
          });
        }
      } catch (e) {
        taskFailed = true;
        if (mounted) {
          setState(() {
            _messages.add(ChatMessage(role: 'assistant', content: '❌ Failed at step ${i + 1}: $e'));
          });
        }
        break;
      }
    }

    if (!taskFailed) {
      notificationService.updateTaskProgress(
        plan['goal'],
        'Task Completed Successfully',
        status: 'Completed',
        progress: 1.0,
      );
    }

    if (mounted) {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }
}
