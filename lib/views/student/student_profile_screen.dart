import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import '../../utils/image_utils.dart';
import '../auth/change_password_screen.dart';
import '../auth/login_screen.dart';

class StudentProfileScreen extends StatefulWidget {
  final String studentId;
  final String studentMobile;

  const StudentProfileScreen({super.key, required this.studentId, required this.studentMobile});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _nameController = TextEditingController();
  final _enrollmentController = TextEditingController();
  final _dobController = TextEditingController();
  String? _selectedGender;
  String _selectedBranch = 'CSE';
  String _selectedYear = '1st Year';
  String _selectedSession = '2025-2026';
  bool _isBranchFixed = false;
  
  bool _loading = true;
  bool _updating = false;
  bool _uploadingPic = false;
  String? _profilePicBase64;
  String? _deviceId;

  List<String> _branches = [];
  final List<String> _years = ['1st Year', '2nd Year', '3rd Year'];
  List<String> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    
    
    final settings = await ApiService.getSettings();
    _branches = List<String>.from(settings['branches'] ?? []);
    _sessions = List<String>.from(settings['sessions'] ?? []);

    if (_branches.isEmpty) _branches = ['CSE', 'IT', 'ECE', 'ME', 'CE'];
    if (_sessions.isEmpty) _sessions = ['2024-2025', '2025-2026'];

    final students = await ApiService.getAllStudents();
    final me = students.firstWhere((s) => s['_id'] == widget.studentId, orElse: () => null);
    
    if (me != null) {
      _nameController.text = me['name'] ?? '';
      _selectedBranch = me['branch'] ?? _branches.first;
      if (!_branches.contains(_selectedBranch)) _branches.add(_selectedBranch);
      
      _selectedYear = me['year'] ?? '1st Year';
      
      _selectedSession = me['session'] ?? _sessions.first;
      if (!_sessions.contains(_selectedSession)) _sessions.add(_selectedSession);

      _enrollmentController.text = me['enrollmentNumber'] ?? '';
      _dobController.text = me['dob'] ?? '';
      if (me['gender'] != null && me['gender'].toString().isNotEmpty) {
        _selectedGender = me['gender'];
      }

      _profilePicBase64 = me['profilePic'];
      _deviceId = me['deviceId'];
      if (me['branch'] != null && me['branch'].toString().isNotEmpty) {
        _isBranchFixed = true;
      }
    } else {
      _selectedBranch = _branches.first;
      _selectedSession = _sessions.first;
    }
    
    setState(() => _loading = false);
  }

  double _getCompletionPercentage() {
    int filled = 0;
    int total = 9;
    if (_nameController.text.trim().isNotEmpty) filled++;
    if (widget.studentMobile.isNotEmpty) filled++;
    if (_selectedBranch.isNotEmpty) filled++;
    if (_selectedYear.isNotEmpty) filled++;
    if (_selectedSession.isNotEmpty) filled++;
    if (_enrollmentController.text.trim().isNotEmpty) filled++;
    if (_dobController.text.trim().isNotEmpty) filled++;
    if (_selectedGender != null && _selectedGender!.isNotEmpty) filled++;
    if (_profilePicBase64 != null && _profilePicBase64!.isNotEmpty) filled++;
    return filled / total;
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);

    if (image != null) {
      setState(() => _uploadingPic = true);
      final bytes = await image.readAsBytes();
      final base64Img = base64Encode(bytes);

      final res = await ApiService.uploadProfilePic(widget.studentId, base64Img);
      if (res['success']) {
        final newPic = res['profilePic'];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('profilePic', newPic);
        setState(() {
          _profilePicBase64 = newPic;
        });
        _showSnack('Profile picture updated', const Color(0xFF10B981));
      } else {
        _showSnack(res['message'], Colors.redAccent);
      }
      setState(() => _uploadingPic = false);
    }
  }

  Future<void> _updateProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showSnack('Name cannot be empty', Colors.redAccent);
      return;
    }

    setState(() => _updating = true);

    final result = await ApiService.updateStudentProfile(
      widget.studentId,
      name: name,
      branch: _selectedBranch,
      year: _selectedYear,
      session: _selectedSession,
      enrollmentNumber: _enrollmentController.text.trim(),
      gender: _selectedGender,
      dob: _dobController.text.trim(),
    );

    setState(() => _updating = false);

    if (result['success']) {
      _showSnack('Profile updated successfully!', const Color(0xFF10B981));
    } else {
      _showSnack(result['message'] ?? 'Failed to update profile', Colors.redAccent);
    }
  }

  void _showFullScreenImage() {
    if (_profilePicBase64 == null || _profilePicBase64!.isEmpty) return;
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image(
                  image: ImageUtils.getImageProvider(_profilePicBase64!)!,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                icon: const Icon(Icons.cancel, color: Colors.white, size: 36),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('My Profile',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Column(
                      children: [
                        SizedBox(
                          height: 100,
                          width: 100,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: CircularProgressIndicator(
                                  value: _getCompletionPercentage(),
                                  backgroundColor: Colors.grey[300],
                                  color: const Color(0xFF10B981),
                                  strokeWidth: 4,
                                ),
                              ),
                              Center(
                                child: GestureDetector(
                                  onTap: _showFullScreenImage,
                                  child: CircleAvatar(
                                    radius: 40,
                                    backgroundColor: Colors.grey[300],
                                    backgroundImage: ImageUtils.getImageProvider(_profilePicBase64),
                                    child: _profilePicBase64 == null || _profilePicBase64!.isEmpty
                                        ? const Icon(Icons.person, size: 40, color: Colors.white)
                                        : null,
                                  ),
                                ),
                              ),
                              if (_uploadingPic)
                                Positioned.fill(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary)),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _uploadingPic ? null : _pickImage,
                                  child: Container(
                                    decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
                                    padding: const EdgeInsets.all(6),
                                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Profile: ${(_getCompletionPercentage() * 100).toInt()}% Complete',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  const Text('Personal Information',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54)),
                  const SizedBox(height: 16),

                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: TextEditingController(text: widget.studentMobile),
                    readOnly: true,
                    enabled: false,
                    decoration: InputDecoration(
                      labelText: 'Mobile Number (Login ID)',
                      prefixIcon: const Icon(Icons.phone_android_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      helperText: 'Mobile number can only be changed by a Teacher',
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: TextEditingController(text: _deviceId ?? 'No device linked'),
                    readOnly: true,
                    enabled: false,
                    decoration: InputDecoration(
                      labelText: 'Registered Device ID',
                      prefixIcon: const Icon(Icons.phonelink_lock),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      helperText: 'Your account is locked to this physical device',
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text('Additional Details (Optional)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54)),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _enrollmentController,
                    decoration: InputDecoration(
                      labelText: 'Enrollment Number',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                    value: _selectedGender,
                    decoration: InputDecoration(
                      labelText: 'Gender',
                      prefixIcon: const Icon(Icons.wc),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: ['Male', 'Female', 'Other'].map((String val) {
                      return DropdownMenuItem(value: val, child: Text(val));
                    }).toList(),
                    onChanged: (val) {
                      setState(() => _selectedGender = val);
                    },
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: _dobController,
                    readOnly: true,
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
                        firstDate: DateTime(1980),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        setState(() {
                          _dobController.text = "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
                        });
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Date of Birth',
                      prefixIcon: const Icon(Icons.calendar_today),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text('Academic Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
                    child: Column(children: [
                      _buildDropdown('Branch', _selectedBranch, _branches, _isBranchFixed ? null : (val) => setState(() => _selectedBranch = val!)),
                      const Divider(height: 24),
                      _buildDropdown('Year', _selectedYear, _years, (val) => setState(() => _selectedYear = val!)),
                      const Divider(height: 24),
                      _buildDropdown('Session', _selectedSession, _sessions, (val) => setState(() => _selectedSession = val!)),
                    ]),
                  ),
                  const SizedBox(height: 32),
                  
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ChangePasswordScreen(userId: widget.studentId)));
                    },
                    icon: const Icon(Icons.lock_reset),
                    label: const Text('Change Password'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      elevation: 0,
                      side: BorderSide(color: Theme.of(context).colorScheme.primary),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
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
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.redAccent,
                      elevation: 0,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton(
                    onPressed: _updating ? null : _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _updating
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('SAVE CHANGES',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                  const SizedBox(height: 32),
                  const Center(child: Text('Version 1.0.0', style: TextStyle(color: Colors.black38, fontSize: 13, fontWeight: FontWeight.w500))),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String?>? onChanged) {
    return Row(children: [
      SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 14, color: Colors.black54))),
      Expanded(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black54),
            items: items.map((String item) => DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)))).toList(),
            onChanged: onChanged,
            disabledHint: Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black38)),
          ),
        ),
      ),
    ]);
  }
}
