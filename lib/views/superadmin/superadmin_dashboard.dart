import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import '../auth/login_screen.dart';
import '../../utils/image_utils.dart';

class SuperadminDashboard extends StatefulWidget {
  final String adminId;
  const SuperadminDashboard({super.key, required this.adminId});

  @override
  State<SuperadminDashboard> createState() => _SuperadminDashboardState();
}

class _SuperadminDashboardState extends State<SuperadminDashboard> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override       
  void initState() {
    super.initState();
    _pages = [
      _SuperadminTeachers(),
      _SuperadminStudents(),
      _SuperadminBatches(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Console', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        backgroundColor: const Color(0xFF1E293B),
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
            },
          ),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        selectedItemColor: const Color(0xFF6366F1),
        unselectedItemColor: Colors.black45,
        backgroundColor: Colors.white,
        elevation: 20,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Teachers'),
          BottomNavigationBarItem(icon: Icon(Icons.school), label: 'Students'),
          BottomNavigationBarItem(icon: Icon(Icons.class_), label: 'Batches'),
        ],
      ),
    );
  }
}

class _SuperadminTeachers extends StatefulWidget {
  @override
  State<_SuperadminTeachers> createState() => _SuperadminTeachersState();
}

class _SuperadminTeachersState extends State<_SuperadminTeachers> {
  List<dynamic> _teachers = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getTeachers();
    setState(() { _teachers = res; _loading = false; });
  }

  Future<void> _delete(String id) async {
    final res = await ApiService.deleteTeacher(id);
    if (res['success']) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Teacher deleted'), backgroundColor: Colors.green));
      _load();
    }
  }

  void _addTeacher() {
    final nameCtrl = TextEditingController();
    final mobileCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final branchCtrl = TextEditingController();

    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text('Add New Teacher', style: TextStyle(fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: mobileCtrl, decoration: const InputDecoration(labelText: 'Mobile')),
            TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'Branch')),
            TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'Password')),
            const SizedBox(height: 8),
            const Text('Note: Password is required for teachers.', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            final res = await ApiService.registerTeacher(name: nameCtrl.text, mobile: mobileCtrl.text, password: passCtrl.text);
            if (res['success']) {
              _load();
            } else {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message']), backgroundColor: Colors.redAccent));
            }
          }, 
          child: const Text('Save'),
        ),
      ],
    ));
  }

  void _editTeacherDetails(Map teacher) {
    final nameCtrl = TextEditingController(text: teacher['name']?.toString() ?? '');
    final mobileCtrl = TextEditingController(text: teacher['mobile']?.toString() ?? '');
    final branchCtrl = TextEditingController(text: teacher['branch']?.toString() ?? '');
    
    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text('Edit Teacher', style: TextStyle(fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: mobileCtrl, decoration: const InputDecoration(labelText: 'Mobile')),
            TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'Branch')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            final res = await ApiService.updateTeacherProfile(teacher['_id'], name: nameCtrl.text, mobile: mobileCtrl.text, branch: branchCtrl.text);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
              if (res['success']) _load();
            }
          }, 
          child: const Text('Save'),
        ),
      ],
    ));
  }

  void _showTeacherDetails(Map teacher) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ImageUtils.getAvatarImage(teacher['profilePic']?.toString(), radius: 40),
            const SizedBox(height: 16),
            Text(teacher['name']?.toString() ?? 'Unknown', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(teacher['mobile']?.toString() ?? 'N/A', style: const TextStyle(fontSize: 16, color: Colors.black54)),
            const SizedBox(height: 4),
            Text('Branch: ${teacher['branch']?.toString() ?? 'N/A'}', style: const TextStyle(fontSize: 14, color: Colors.black54)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _editTeacherDetails(teacher);
              },
              icon: const Icon(Icons.edit),
              label: const Text('Edit Teacher Details'),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(45)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: _loading 
        ? const Center(child: CircularProgressIndicator()) 
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _teachers.length,
              itemBuilder: (context, i) {
                final t = _teachers[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    onTap: () => _showTeacherDetails(t),
                    leading: ImageUtils.getAvatarImage(t['profilePic']?.toString()),
                    title: Text(t['name']?.toString() ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${t['branch']?.toString() ?? 'No Branch'} | ${t['mobile']?.toString() ?? ''}'),
                    trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _delete(t['_id'])),
                  ),
                );
              },
            ),
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTeacher,
        icon: const Icon(Icons.add),
        label: const Text('Add Teacher'),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
      ),
    );
  }
}

class _SuperadminStudents extends StatefulWidget {
  @override
  State<_SuperadminStudents> createState() => _SuperadminStudentsState();
}

class _SuperadminStudentsState extends State<_SuperadminStudents> {
  List<dynamic> _students = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getAllStudents();
    setState(() { _students = res; _loading = false; });
  }

  Future<void> _delete(String id) async {
    final res = await ApiService.deleteStudent(id);
    if (res['success']) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student deleted'), backgroundColor: Colors.green));
      _load();
    }
  }

  void _addStudent() {
    final nameCtrl = TextEditingController();
    final mobileCtrl = TextEditingController();
    final branchCtrl = TextEditingController();
    final yearCtrl = TextEditingController();
    final sessionCtrl = TextEditingController();

    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text('Add New Student', style: TextStyle(fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: mobileCtrl, decoration: const InputDecoration(labelText: 'Mobile')),
            TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'Branch')),
            TextField(controller: yearCtrl, decoration: const InputDecoration(labelText: 'Year')),
            TextField(controller: sessionCtrl, decoration: const InputDecoration(labelText: 'Session')),
            const SizedBox(height: 8),
            const Text('Note: Password will be auto-generated as student@mobile.', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            final res = await ApiService.onboardStudent(name: nameCtrl.text, mobile: mobileCtrl.text, branch: branchCtrl.text, year: yearCtrl.text, session: sessionCtrl.text);
            if (res['success']) {
              _load();
            } else {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message']), backgroundColor: Colors.redAccent));
            }
          }, 
          child: const Text('Save'),
        ),
      ],
    ));
  }

  void _editStudentDetails(Map student) {
    final nameCtrl = TextEditingController(text: student['name']?.toString() ?? '');
    final mobileCtrl = TextEditingController(text: student['mobile']?.toString() ?? '');
    final branchCtrl = TextEditingController(text: student['branch']?.toString() ?? '');
    final yearCtrl = TextEditingController(text: student['year']?.toString() ?? '');
    final sessionCtrl = TextEditingController(text: student['session']?.toString() ?? '');
    
    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text('Edit Student', style: TextStyle(fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: mobileCtrl, decoration: const InputDecoration(labelText: 'Mobile')),
            TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'Branch')),
            TextField(controller: yearCtrl, decoration: const InputDecoration(labelText: 'Year')),
            TextField(controller: sessionCtrl, decoration: const InputDecoration(labelText: 'Session')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            final res = await ApiService.updateStudentProfile(
              student['_id'],
              name: nameCtrl.text, mobile: mobileCtrl.text, branch: branchCtrl.text, year: yearCtrl.text, session: sessionCtrl.text
            );
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
              if (res['success']) _load();
            }
          }, 
          child: const Text('Save'),
        ),
      ],
    ));
  }

  void _showStudentDetails(Map student) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: ImageUtils.getAvatarImage(student['profilePic']?.toString(), radius: 40)),
            const SizedBox(height: 16),
            Text(student['name']?.toString() ?? 'Unknown', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(student['mobile']?.toString() ?? 'N/A', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.black54)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(children: [const Text('Branch', style: TextStyle(color: Colors.black54, fontSize: 12)), Text(student['branch']?.toString() ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold))]),
                Column(children: [const Text('Year', style: TextStyle(color: Colors.black54, fontSize: 12)), Text(student['year']?.toString() ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold))]),
                Column(children: [const Text('Session', style: TextStyle(color: Colors.black54, fontSize: 12)), Text(student['session']?.toString() ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold))]),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _editStudentDetails(student);
              },
              icon: const Icon(Icons.edit),
              label: const Text('Edit Details'),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(45)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: _loading 
        ? const Center(child: CircularProgressIndicator()) 
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _students.length,
              itemBuilder: (context, i) {
                final s = _students[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    onTap: () => _showStudentDetails(s),
                    leading: ImageUtils.getAvatarImage(s['profilePic']?.toString()),
                    title: Text(s['name']?.toString() ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${s['branch']?.toString() ?? ''} - ${s['mobile']?.toString() ?? ''}'),
                    trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _delete(s['_id'])),
                  ),
                );
              },
            ),
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addStudent,
        icon: const Icon(Icons.add),
        label: const Text('Add Student'),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
      ),
    );
  }
}

class _SuperadminBatches extends StatefulWidget {
  @override
  State<_SuperadminBatches> createState() => _SuperadminBatchesState();
}

class _SuperadminBatchesState extends State<_SuperadminBatches> {
  List<dynamic> _batches = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getAllBatches();
    setState(() { _batches = res; _loading = false; });
  }

  Future<void> _delete(String id) async {
    final res = await ApiService.deleteBatch(id);
    if (res['success']) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Batch deleted'), backgroundColor: Colors.green));
      _load();
    }
  }

  void _addBatch() async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    final teachers = await ApiService.getTeachers();
    final students = await ApiService.getAllStudents();
    if (!mounted) return;
    Navigator.pop(context);

    final nameCtrl = TextEditingController();
    String? selectedTeacherId;
    List<String> selectedStudentIds = [];

    showDialog(context: context, builder: (context) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Create New Batch', style: TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Batch Name')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'Select Teacher'),
                    value: selectedTeacherId,
                    isExpanded: true,
                    items: teachers.map<DropdownMenuItem<String>>((t) => DropdownMenuItem(value: t['_id'], child: Text(t['name']?.toString() ?? 'Unknown'))).toList(),
                    onChanged: (val) => setDialogState(() => selectedTeacherId = val),
                  ),
                  const SizedBox(height: 16),
                  const Align(alignment: Alignment.centerLeft, child: Text('Select Students:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
                  const SizedBox(height: 8),
                  Flexible(
                    child: Container(
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: students.length,
                        itemBuilder: (_, i) {
                          final s = students[i];
                          final isSelected = selectedStudentIds.contains(s['_id']);
                          return CheckboxListTile(
                            title: Text(s['name']?.toString() ?? 'Unknown'),
                            subtitle: Text('${s['branch']?.toString() ?? ''} - ${s['mobile']?.toString() ?? ''}', style: const TextStyle(fontSize: 12)),
                            value: isSelected,
                            dense: true,
                            onChanged: (val) {
                              setDialogState(() {
                                if (val == true) selectedStudentIds.add(s['_id']);
                                else selectedStudentIds.remove(s['_id']);
                              });
                            },
                          );
                        },
                      ),
                    ),
                  )
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.isEmpty || selectedTeacherId == null || selectedStudentIds.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields and select at least one student'), backgroundColor: Colors.redAccent));
                    return;
                  }
                  Navigator.pop(context);
                  final res = await ApiService.createBatch(name: nameCtrl.text, teacherId: selectedTeacherId!, studentIds: selectedStudentIds);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
                    if (res['success']) _load();
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        }
      );
    });
  }

  void _editBatchDetails(Map batch) {
    final nameCtrl = TextEditingController(text: batch['name']?.toString() ?? '');
    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text('Edit Batch', style: TextStyle(fontWeight: FontWeight.bold)),
      content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Batch Name')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            final res = await ApiService.editBatch(batch['_id'], nameCtrl.text);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
              if (res['success']) _load();
            }
          }, 
          child: const Text('Save'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: _loading 
        ? const Center(child: CircularProgressIndicator()) 
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _batches.length,
              itemBuilder: (context, i) {
                final b = _batches[i];
                final students = b['students'] as List? ?? [];
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(b['name']?.toString() ?? 'Unknown Batch', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit, color: Colors.blueAccent), onPressed: () => _editBatchDetails(b), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                const SizedBox(width: 16),
                                IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _delete(b['_id']), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                              ],
                            )
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Teacher: ${b['teacherId']?['name']?.toString() ?? 'Unknown'}', style: const TextStyle(color: Colors.black54)),
                        const SizedBox(height: 12),
                        Text('${students.length} Students Enrolled', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF6366F1))),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addBatch,
        icon: const Icon(Icons.add),
        label: const Text('Add Batch'),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
      ),
    );
  }
}
