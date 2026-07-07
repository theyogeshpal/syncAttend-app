import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class OnboardStudentScreen extends StatefulWidget {
  final String teacherId;
  const OnboardStudentScreen({super.key, required this.teacherId});

  @override
  State<OnboardStudentScreen> createState() => _OnboardStudentScreenState();
}

class _OnboardStudentScreenState extends State<OnboardStudentScreen> {
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  String? _selectedBranch;
  String _selectedYear = '1st Year';
  String? _selectedSession;
  bool _isLoading = true;

  List<String> _branches = [];
  final List<String> _years = ['1st Year', '2nd Year', '3rd Year'];
  List<String> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await ApiService.getSettings();
    setState(() {
      _branches = List<String>.from(settings['branches'] ?? []);
      _sessions = List<String>.from(settings['sessions'] ?? []);

      if (_branches.isEmpty) _branches = ['CSE', 'IT', 'ECE', 'ME', 'CE'];
      if (_sessions.isEmpty) _sessions = ['2024-2025', '2025-2026'];

      _selectedBranch = _branches.first;
      _selectedSession = _sessions.first;
      _isLoading = false;
    });
  }

  Future<void> _submitOnboardForm() async {
    final name = _nameController.text.trim();
    final mobile = _mobileController.text.trim();

    if (name.isEmpty || mobile.isEmpty) {
      _showSnack('Name and Mobile Number are required!', Colors.redAccent);
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.onboardStudent(
      name: name,
      mobile: mobile,
      branch: _selectedBranch ?? '',
      year: _selectedYear,
      session: _selectedSession ?? '',
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (result['success']) {
      final defaultPassword = 'student@$mobile';
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Color(0xFF10B981)),
              SizedBox(width: 10),
              Text('Onboard Success'),
            ],
          ),
          content: Text(
            'Student registered successfully!\n\nLogin ID: $mobile\nDefault Password: $defaultPassword\n\nThis profile is now available for batch allocation.',
            style: const TextStyle(fontSize: 14, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _nameController.clear();
                _mobileController.clear();
                Navigator.pop(context);
              },
              child: const Text('OK', style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else {
      _showSnack(result['message'], Colors.redAccent);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('Global Student Onboarding',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Register New Profile',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
              const Text('Add student to the shared institution database pool.',
                  style: TextStyle(fontSize: 13, color: Colors.black45)),
              const SizedBox(height: 32),

              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Student Full Name *',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _mobileController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Mobile Number (Login ID) *',
                  prefixIcon: const Icon(Icons.phone_android_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 28),

              const Text('Academic Categorization',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54)),
              const SizedBox(height: 14),

              if (_selectedBranch != null)
                _buildDropdown('Department Branch', _selectedBranch!, _branches,
                    (val) => setState(() => _selectedBranch = val!)),
              const SizedBox(height: 16),
              _buildDropdown('Academic Year', _selectedYear, _years,
                  (val) => setState(() => _selectedYear = val!)),
              const SizedBox(height: 16),
              if (_selectedSession != null)
                _buildDropdown('Session', _selectedSession!, _sessions,
                    (val) => setState(() => _selectedSession = val!)),
              const SizedBox(height: 36),

              ElevatedButton(
                onPressed: _isLoading ? null : _submitOnboardForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('ONBOARD TO REGISTRY',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          border: InputBorder.none,
          labelStyle: const TextStyle(fontSize: 13, color: Colors.black45),
        ),
        items: items.map((v) => DropdownMenuItem(value: v, child: Text(v,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)))).toList(),
        onChanged: onChanged,
      ),
    );
  }
}
