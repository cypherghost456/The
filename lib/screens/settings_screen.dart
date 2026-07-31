import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ai_service.dart';
import '../services/auth_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameController = TextEditingController();
  final _baseUrlController = TextEditingController();
  final _modelController = TextEditingController();
  final _apiKeyController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final aiService = context.watch<AiService>();
    final authService = context.watch<AuthService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('USER PROFILE', style: TextStyle(fontWeight: FontWeight.bold)),
          ListTile(
            leading: CircleAvatar(backgroundImage: NetworkImage(authService.user?.avatarUrl ?? '')),
            title: Text(authService.user?.name ?? ''),
            subtitle: Text(authService.user?.email ?? ''),
          ),
          const Divider(),
          const Text('AI PROVIDERS', style: TextStyle(fontWeight: FontWeight.bold)),
          ...aiService.providers.map((p) => ListTile(
            title: Text(p.name),
            subtitle: Text(p.model),
            trailing: p.name == aiService.currentProvider?.name 
              ? const Icon(Icons.check_circle, color: Colors.green)
              : null,
            onTap: () => aiService.switchProvider(p.name),
          )),
          ElevatedButton(
            onPressed: () => _showAddProviderDialog(context),
            child: const Text('ADD PROVIDER'),
          ),
          const Divider(),
          const Text('CAPABILITIES', style: TextStyle(fontWeight: FontWeight.bold)),
          SwitchListTile(
            title: const Text('Image Generation'),
            value: true,
            onChanged: (v) {},
          ),
          SwitchListTile(
            title: const Text('Video Generation'),
            value: true,
            onChanged: (v) {},
          ),
          SwitchListTile(
            title: const Text('Web Search'),
            value: true,
            onChanged: (v) {},
          ),
        ],
      ),
    );
  }

  void _showAddProviderDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add AI Provider'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Name (e.g. OpenAI)')),
            TextField(controller: _baseUrlController, decoration: const InputDecoration(labelText: 'Base URL')),
            TextField(controller: _modelController, decoration: const InputDecoration(labelText: 'Model')),
            TextField(controller: _apiKeyController, decoration: const InputDecoration(labelText: 'API Key'), obscureText: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(
            onPressed: () {
              context.read<AiService>().addProvider(AiProvider(
                name: _nameController.text,
                baseUrl: _baseUrlController.text,
                model: _modelController.text,
                apiKey: _apiKeyController.text,
              ));
              Navigator.pop(context);
            },
            child: const Text('ADD'),
          ),
        ],
      ),
    );
  }
}
