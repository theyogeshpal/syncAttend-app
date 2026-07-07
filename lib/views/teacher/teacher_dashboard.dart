import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import 'dart:convert';
import '../auth/login_screen.dart';
import '../../utils/image_utils.dart';
import 'teacher_manage_students_screen.dart';
import 'manage_batch_sheet.dart';
import 'teacher_attendance_screen.dart';
import 'teacher_profile_screen.dart';
import '../auth/change_password_screen.dart';
import 'manage_settings_screen.dart';
import 'teacher_batches_screen.dart';

class TeacherDashboard extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  const TeacherDashboard({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      _TeacherHomePage(
        teacherId: widget.teacherId,
        teacherName: widget.teacherName,
      ),
      TeacherManageStudentsScreen(teacherId: widget.teacherId),
      TeacherBatchesScreen(teacherId: widget.teacherId),
      TeacherProfileScreen(teacherId: widget.teacherId),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) {
          setState(() => _currentIndex = i);
        },
        selectedItemColor: const Color(0xFF6366F1),
        unselectedItemColor: Colors.black38,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 20,
        backgroundColor: Colors.white,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_alt_outlined),
            label: 'Students',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.class_outlined),
            label: 'Batches',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _TeacherHomePage extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  const _TeacherHomePage({required this.teacherId, required this.teacherName});

  @override
  State<_TeacherHomePage> createState() => _TeacherHomePageState();
}

class _TeacherHomePageState extends State<_TeacherHomePage> {
  List<dynamic> _batches = [];
  bool _loading = true;
  String? _profilePicBase64;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final b = await ApiService.getTeacherBatches(widget.teacherId);
    setState(() {
      _batches = b;
      _loading = false;
      _profilePicBase64 = prefs.getString('profilePic');
    });
  }

  Future<void> _startSession(Map batch) async {
    _snack('Getting your location...', Colors.amber);
    try {
      bool svc = await Geolocator.isLocationServiceEnabled();
      if (!svc) {
        _snack('Enable GPS first.', Colors.redAccent);
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _snack('Location permission denied.', Colors.redAccent);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
        ),
      );
      final result = await ApiService.startSession(
        batchId: batch['_id'],
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      _snack(
        result['message'],
        result['success'] ? const Color(0xFF10B981) : Colors.redAccent,
      );
      _load();
    } catch (e) {
      _snack('Location error: $e', Colors.redAccent);
    }
  }

  Future<void> _endSession(Map batch) async {
    final result = await ApiService.endSession(batch['_id']);
    _snack(
      result['message'],
      result['success'] ? Colors.orange : Colors.redAccent,
    );
    _load();
  }

  Future<void> _deleteBatch(Map batch) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Batch'),
        content: Text(
          'Delete "${batch['name']}" and all its attendance records?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final result = await ApiService.deleteBatch(batch['_id']);
      _snack(
        result['message'],
        result['success'] ? const Color(0xFF10B981) : Colors.redAccent,
      );
      _load();
    }
  }

  Future<void> _editBatch(Map batch) async {
    final TextEditingController nameController = TextEditingController(
      text: batch['name'],
    );
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Batch Name'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Batch Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Save',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );

    if (confirm == true &&
        nameController.text.trim().isNotEmpty &&
        nameController.text.trim() != batch['name']) {
      final result = await ApiService.editBatch(
        batch['_id'],
        nameController.text.trim(),
      );
      _snack(
        result['message'],
        result['success'] ? const Color(0xFF10B981) : Colors.redAccent,
      );
      if (result['success']) {
        _load();
      }
    }
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final live = _batches.where((b) => b['isClassActive'] == true).length;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ImageUtils.getAvatarImage(
                _profilePicBase64,
                radius: 18,
                defaultIcon: Icons.person_rounded,
                iconColor: Colors.white
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'SyncAttend',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: const Color(0xFF1E293B),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Color(0xFF64748B)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ManageSettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.lock_reset_rounded,
              color: Color(0xFF6366F1),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ChangePasswordScreen(userId: widget.teacherId),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF64748B)),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: const Color(0xFF6366F1),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Welcome, ${widget.teacherName} 👋',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Manage your batches and attendance sessions',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  _stat(
                    '${_batches.length}',
                    'Total Batches',
                    Icons.folder_copy_rounded,
                    const Color(0xFF6366F1),
                    const Color(0xFF818CF8),
                  ),
                  const SizedBox(width: 16),
                  _stat(
                    '$live',
                    'Live Sessions',
                    Icons.sensors_rounded,
                    const Color(0xFFEC4899),
                    const Color(0xFFF472B6),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              Text(
                'My Batches',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 16),

              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: Color(0xFF6366F1)),
                  ),
                )
              else if (_batches.isEmpty)
                _empty()
              else
                ...(_batches.map((batch) => _batchCard(batch))),

              // Appended Footer Pattern
              if (!_loading) _bottomPromoBanner(),

              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Developed by ',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                  GestureDetector(
                    onTap: () async {
                      final url = Uri.parse('https://yogesh-pal.netlify.app/');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(
                          url,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    child: const Text(
                      'Yogesh Pal',
                      style: TextStyle(
                        color: Color(0xFF6366F1),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _batchCard(dynamic batch) {
    final bool isActive = batch['isClassActive'] ?? false;
    final int count = (batch['students'] as List?)?.length ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isActive
                ? const Color(0xFFEC4899).withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: isActive
              ? const Color(0xFFEC4899).withValues(alpha: 0.5)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.book_rounded,
                    color: Color(0xFF6366F1),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        batch['name'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$count students enrolled',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isActive) _liveBadge(),
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: Color(0xFF94A3B8),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (val) {
                    if (val == 'edit') {
                      _editBatch(batch);
                    } else if (val == 'delete') {
                      _deleteBatch(batch);
                    } else if (val == 'manage') {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => FractionallySizedBox(
                          heightFactor: 0.9,
                          child: ManageBatchSheet(
                            batchId: batch['_id'],
                            batchName: batch['name'],
                          ),
                        ),
                      ).then((_) => _load());
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'manage',
                      child: Row(
                        children: [
                          Icon(Icons.people_rounded, size: 20),
                          SizedBox(width: 12),
                          Text('Manage Students'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_rounded, size: 20),
                          SizedBox(width: 12),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_rounded,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Delete',
                            style: TextStyle(color: Colors.redAccent),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TeacherAttendanceScreen(
                          batchId: batch['_id'],
                          batchName: batch['name'],
                          students: List<Map<String, dynamic>>.from(
                            batch['students'] ?? [],
                          ),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.analytics_rounded, size: 18),
                    label: const Text(
                      'Attendance',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF64748B),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        isActive ? _endSession(batch) : _startSession(batch),
                    icon: Icon(
                      isActive
                          ? Icons.stop_circle_rounded
                          : Icons.play_circle_fill_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isActive ? 'End Session' : 'Start Session',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isActive
                          ? Colors.redAccent
                          : const Color(0xFF6366F1),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _liveBadge() => Container(
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFEC4899).withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Row(
      children: [
        Icon(Icons.sensors_rounded, color: Color(0xFFEC4899), size: 14),
        SizedBox(width: 4),
        Text(
          'LIVE',
          style: TextStyle(
            color: Color(0xFFEC4899),
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ],
    ),
  );

  Widget _stat(
    String val,
    String label,
    IconData icon,
    Color color1,
    Color color2,
  ) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color1, color2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color1.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            val,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _empty() => Container(
    padding: const EdgeInsets.all(40),
    alignment: Alignment.center,
    child: Column(
      children: [
        Image.asset('assets/empty.png', height: 120, fit: BoxFit.contain),
        const SizedBox(height: 24),
        const Text(
          'No batches yet',
          style: TextStyle(
            fontSize: 16,
            color: Colors.black45,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Go to Batches tab to create one',
          style: TextStyle(fontSize: 13, color: Colors.black38),
        ),
      ],
    ),
  );

  Widget _bottomPromoBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 32, bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'SYNCATTEND CLOUD',
                    style: TextStyle(
                      color: Color(0xFF818CF8),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your records are secured & synced in real-time.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Powered by advanced GPS geofencing technology.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.cloud_done_rounded,
              color: Color(0xFF818CF8),
              size: 40,
            ),
          ),
        ],
      ),
    );
  }
}
