import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class ManageSettingsScreen extends StatefulWidget {
  const ManageSettingsScreen({super.key});

  @override
  State<ManageSettingsScreen> createState() => _ManageSettingsScreenState();
}

class _ManageSettingsScreenState extends State<ManageSettingsScreen> {
  bool _loading = true;
  List<String> _branches = [];
  List<String> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _loading = true);
    final data = await ApiService.getSettings();
    setState(() {
      _branches = List<String>.from(data['branches'] ?? []);
      _sessions = List<String>.from(data['sessions'] ?? []);
      _loading = false;
    });
  }

  Future<void> _addSetting(String key, String title) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add $title'),
        content: TextField(controller: ctrl, decoration: InputDecoration(labelText: '$title Name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Add')),
        ],
      ),
    );

    if (res != null && res.isNotEmpty) {
      setState(() => _loading = true);
      final resp = await ApiService.addSettingValue(key, res);
      if (resp['success']) {
        await _loadSettings();
      } else {
        setState(() => _loading = false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(resp['message'])));
      }
    }
  }

  Future<void> _removeSetting(String key, String value) async {
    setState(() => _loading = true);
    final resp = await ApiService.removeSettingValue(key, value);
    if (resp['success']) {
      await _loadSettings();
    } else {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(resp['message'])));
    }
  }

  Widget _buildList(String key, String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            IconButton(icon: Icon(Icons.add_circle, color: Theme.of(context).colorScheme.primary), onPressed: () => _addSetting(key, title)),
          ],
        ),
        const Divider(),
        if (items.isEmpty) const Text('No items added yet.', style: TextStyle(color: Colors.grey)),
        ...items.map((item) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(item),
          trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.redAccent), onPressed: () => _removeSetting(key, item)),
        )),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Settings'), backgroundColor: Colors.white, foregroundColor: Colors.black87, elevation: 0),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildList('branches', 'Departments (Branches)', _branches),
                  _buildList('sessions', 'Academic Sessions', _sessions),
                ],
              ),
            ),
    );
  }
}
