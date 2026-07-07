import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/image_utils.dart';
import 'student_detail_sheet.dart';
import 'onboard_student_screen.dart';

class TeacherManageStudentsScreen extends StatefulWidget {
  final String teacherId;
  const TeacherManageStudentsScreen({super.key, required this.teacherId});

  @override
  State<TeacherManageStudentsScreen> createState() => _TeacherManageStudentsScreenState();
}

class _TeacherManageStudentsScreenState extends State<TeacherManageStudentsScreen> {
  bool _loading = true;
  List<dynamic> _students = [];
  List<dynamic> _filteredStudents = [];
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() => _loading = true);
    final students = await ApiService.getAllStudents();
    setState(() {
      _students = students;
      _filteredStudents = students;
      _loading = false;
    });
  }

  void _filter(String query) {
    if (query.isEmpty) {
      setState(() => _filteredStudents = _students);
    } else {
      final q = query.toLowerCase();
      setState(() {
        _filteredStudents = _students.where((s) =>
            s['name'].toString().toLowerCase().contains(q) ||
            s['mobile'].toString().toLowerCase().contains(q) ||
            s['branch'].toString().toLowerCase().contains(q)).toList();
      });
    }
  }

  void _openStudentDetails(dynamic student) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.9,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: StudentDetailSheet(studentId: student['_id'], studentName: student['name'], profilePic: student['profilePic']?.toString()),
        ),
      ),
    ).then((_) => _loadStudents());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Students'),
        automaticallyImplyLeading: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _filter,
                    decoration: const InputDecoration(
                      hintText: 'Search by name, mobile, or branch...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                Expanded(
                  child: _filteredStudents.isEmpty
                      ? Center(child: Text('No students found.', style: TextStyle(color: Colors.grey[500])))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: _filteredStudents.length,
                          itemBuilder: (context, index) {
                            final s = _filteredStudents[index];
                            return Card(
                              child: ListTile(
                                onTap: () => _openStudentDetails(s),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                leading: ImageUtils.getAvatarImage(s['profilePic']?.toString(), radius: 24, defaultIcon: Icons.person, iconColor: Colors.black26),
                                title: Text(s['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                subtitle: Text('${s['branch'] ?? 'N/A'} • ${s['year'] ?? 'N/A'}\nMobile: ${s['mobile'] ?? 'N/A'}', style: const TextStyle(height: 1.4)),
                                isThreeLine: true,
                                trailing: const Icon(Icons.chevron_right, color: Colors.black26),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFEC4899).withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => OnboardStudentScreen(teacherId: widget.teacherId)))
              .then((_) => _loadStudents());
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          highlightElevation: 0,
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text('Add Student', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
