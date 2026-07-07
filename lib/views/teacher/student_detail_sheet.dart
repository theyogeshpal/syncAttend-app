import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/image_utils.dart';

class StudentDetailSheet extends StatefulWidget {
  final String studentId;
  final String studentName;
  final String? profilePic;

  const StudentDetailSheet({super.key, required this.studentId, required this.studentName, this.profilePic});

  @override
  State<StudentDetailSheet> createState() => _StudentDetailSheetState();
}

class _StudentDetailSheetState extends State<StudentDetailSheet> {
  List<dynamic> _records = [];
  Map<String, dynamic>? _student;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final records = await ApiService.getStudentAttendanceHistory(widget.studentId);
    final students = await ApiService.getAllStudents();
    final me = students.firstWhere((s) => s['_id'] == widget.studentId, orElse: () => null);
    setState(() { 
      _records = records; 
      _student = me;
      _loading = false; 
    });
  }

  double _getCompletionPercentage() {
    if (_student == null) return 0.0;
    int filled = 0;
    int total = 9;
    if ((_student!['name'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['mobile'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['branch'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['year'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['session'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['enrollmentNumber'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['gender'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['dob'] ?? '').toString().trim().isNotEmpty) filled++;
    if ((_student!['profilePic'] ?? '').toString().trim().isNotEmpty) filled++;
    return filled / total;
  }

  Future<void> _resetDevice() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset Device ID'),
        content: const Text('Are you sure you want to reset this student\'s device ID? They will be able to log in from a new device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );

    if (confirm == true) {
      final res = await ApiService.resetStudentDevice(widget.studentId);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
    }
  }

  Future<void> _editProfile() async {
    if (_student == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not load student details')));
      return;
    }

    final nameController = TextEditingController(text: _student!['name']);
    final mobileController = TextEditingController(text: _student!['mobile']);
    final enrollmentController = TextEditingController(text: _student!['enrollmentNumber']);
    final dobController = TextEditingController(text: _student!['dob']);
    
    String? gender = _student!['gender'];
    if (gender != null && gender.isEmpty) gender = null;

    final settings = await ApiService.getSettings();
    List<String> branches = List<String>.from(settings['branches'] ?? []);
    List<String> sessions = List<String>.from(settings['sessions'] ?? []);

    if (branches.isEmpty) branches = ['CSE', 'IT', 'ECE', 'ME', 'CE'];
    if (sessions.isEmpty) sessions = ['2024-2025', '2025-2026'];

    String branch = _student!['branch'] ?? branches.first;
    if (!branches.contains(branch)) branches.add(branch);

    String year = _student!['year'] ?? '1st Year';
    
    String session = _student!['session'] ?? sessions.first;
    if (!sessions.contains(session)) sessions.add(session);

    if (!mounted) return;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Student'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
                TextField(controller: mobileController, decoration: const InputDecoration(labelText: 'Mobile Number')),
                DropdownButtonFormField<String>(
                  initialValue: branch,
                  items: branches.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => branch = v!,
                  decoration: const InputDecoration(labelText: 'Branch'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: year,
                  items: ['1st Year', '2nd Year', '3rd Year'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => year = v!,
                  decoration: const InputDecoration(labelText: 'Year'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: session,
                  items: sessions.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => session = v!,
                  decoration: const InputDecoration(labelText: 'Session'),
                ),
                TextField(controller: enrollmentController, decoration: const InputDecoration(labelText: 'Enrollment Number')),
                DropdownButtonFormField<String>(
                  value: gender,
                  items: ['Male', 'Female', 'Other'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => gender = v,
                  decoration: const InputDecoration(labelText: 'Gender'),
                ),
                TextField(
                  controller: dobController,
                  decoration: const InputDecoration(labelText: 'DOB (dd/mm/yyyy)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final res = await ApiService.updateStudentProfile(
                widget.studentId,
                name: nameController.text.trim(),
                mobile: mobileController.text.trim(),
                branch: branch,
                year: year,
                session: session,
                enrollmentNumber: enrollmentController.text.trim(),
                gender: gender,
                dob: dobController.text.trim(),
              );
              if (!dialogContext.mounted) return;
              if (res['success']) {
                Navigator.pop(dialogContext, true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated successfully')));
      _loadHistory(); // reload to get new details
    }
  }

  Color _boxColor(String? status) {
    switch (status) {
      case 'Present': return const Color(0xFF10B981);
      case 'Absent': return const Color(0xFFEF4444);
      case 'Holiday': return const Color(0xFF8B5CF6);
      case 'Sunday': return const Color(0xFFF97316);
      default: return const Color(0xFFE2E8F0);
    }
  }

  Future<void> _deleteStudent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Student'),
        content: const Text('Are you sure you want to permanently delete this student? All their data will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );

    if (confirm == true) {
      final res = await ApiService.deleteStudent(widget.studentId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
        if (res['success']) Navigator.pop(context); // Close the sheet
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Build a map of day -> status for current month
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
    final Map<int, String> dayStatusMap = {};

    for (final r in _records) {
      try {
        final date = DateTime.parse(r['date']);
        if (date.month == now.month && date.year == now.year) {
          dayStatusMap[date.day] = r['status'];
        }
      } catch (_) {}
    }

    final presentCount = _records.where((r) => r['status'] == 'Present').length;
    final totalCount = _records.length;
    final percentage = totalCount > 0 ? (presentCount / totalCount * 100) : 0.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: _loading
          ? const SizedBox(height: 200,
              child: Center(child: CircularProgressIndicator(color: Color(0xFF10B981))))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 52, height: 52,
                          child: CircularProgressIndicator(
                            value: _getCompletionPercentage(),
                            color: const Color(0xFF10B981),
                            backgroundColor: Colors.grey[200],
                            strokeWidth: 3,
                          ),
                        ),
                        ImageUtils.getAvatarImage(widget.profilePic, radius: 22, defaultIcon: Icons.person, iconColor: Colors.black26),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.studentName,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Profile: ${(_getCompletionPercentage() * 100).toInt()}% Complete',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF10B981), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20, color: Color(0xFF10B981)),
                          onPressed: _editProfile,
                        ),
                        IconButton(
                          icon: const Icon(Icons.phonelink_erase, size: 20, color: Colors.orange),
                          onPressed: _resetDevice,
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_forever, size: 20, color: Colors.redAccent),
                          onPressed: _deleteStudent,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20, color: Colors.black45),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(),
                if (_student != null) ...[
                  const SizedBox(height: 10),
                  const Text('Student Details', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      _infoBadge(Icons.account_balance, _student!['branch'] ?? 'No Branch'),
                      _infoBadge(Icons.school, _student!['year'] ?? 'No Year'),
                      _infoBadge(Icons.phone, _student!['mobile'] ?? 'N/A'),
                      _infoBadge(Icons.badge, _student!['enrollmentNumber'] ?? 'No Enrollment'),
                      _infoBadge(Icons.wc, _student!['gender'] ?? 'No Gender'),
                      _infoBadge(Icons.cake, _student!['dob'] ?? 'No DOB'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                ],
                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Overall Attendance:',
                        style: TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w500)),
                    Text('${percentage.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: percentage >= 75 ? const Color(0xFF10B981) : Colors.redAccent,
                        )),
                  ],
                ),
                const SizedBox(height: 24),

                Text('Monthly Ledger (${_monthName(now.month)} ${now.year})',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 14),

                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: daysInMonth,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                    childAspectRatio: 1.0,
                  ),
                  itemBuilder: (context, index) {
                    final day = index + 1;
                    String? status = dayStatusMap[day];

                    final date = DateTime(now.year, now.month, day);
                    if (status == null) {
                      if (date.weekday == DateTime.sunday) {
                        status = 'Sunday';
                      } else if (date.isBefore(DateTime(now.year, now.month, now.day))) {
                        status = 'Absent';
                      }
                    }

                    return Container(
                      decoration: BoxDecoration(
                        color: _boxColor(status),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Text('$day',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: status != null && status != 'No Class' ? Colors.white : Colors.black45,
                          )),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Legend
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _legendItem(const Color(0xFF10B981), 'Present'),
                    _legendItem(const Color(0xFFEF4444), 'Absent'),
                    _legendItem(const Color(0xFF8B5CF6), 'Holiday'),
                    _legendItem(const Color(0xFFF97316), 'Sunday'),
                    _legendItem(const Color(0xFFE2E8F0), 'No Class'),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ],
    );
  }

  Widget _infoBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF64748B)),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return months[month - 1];
  }
}
