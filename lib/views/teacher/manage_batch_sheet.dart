import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/api_service.dart';
import '../../utils/image_utils.dart';

class ManageBatchSheet extends StatefulWidget {
  final String batchId;
  final String batchName;

  const ManageBatchSheet({super.key, required this.batchId, required this.batchName});

  @override
  State<ManageBatchSheet> createState() => _ManageBatchSheetState();
}

class _ManageBatchSheetState extends State<ManageBatchSheet> {
  bool _loading = true;
  List<dynamic> _allStudents = [];
  List<dynamic> _batchStudents = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    
    // Get all students and batch info
    final allStudentsRes = await ApiService.getAllStudents();
    // Re-fetch batch to get fresh list of students
    // Since getTeacherBatches returns all batches, let's just get students for this batch by finding it
    // Wait, let's just fetch all students and filter by batchId? No, ApiService doesn't have getBatchById.
    // Instead, we can just fetch all students and let the parent pass the list of current students, but it's better to reload.
    // Let's get the teacher's batches (or just use getAttendanceByBatch to get enrolled students)
    
    // Actually, `getAttendanceByBatch` returns present and absent students for today, which effectively gives us all students in the batch!
    final batchRes = await ApiService.getMonthlyAttendance(widget.batchId); // This returns the matrix with all students
    
    if (batchRes['success']) {
      final matrix = batchRes['data']['matrix'] as List<dynamic>;
      _batchStudents = matrix.map((e) {
        final st = allStudentsRes.firstWhere((s) => s['_id'] == e['studentId'], orElse: () => null);
        return {
          '_id': e['studentId'],
          'name': e['name'],
          'mobile': e['mobile'],
          'profilePic': st != null ? st['profilePic'] : null,
          'branch': st != null ? st['branch'] : 'N/A',
          'year': st != null ? st['year'] : 'N/A',
          'session': st != null ? st['session'] : 'N/A',
        };
      }).toList();
    }
    
    setState(() {
      _allStudents = allStudentsRes;
      _loading = false;
    });
  }

  Future<void> _removeStudent(String studentId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Student'),
        content: const Text('Remove this student from the batch?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );

    if (confirm == true) {
      final res = await ApiService.removeStudentFromBatch(widget.batchId, studentId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
        _loadData();
      }
    }
  }

  void _openAddStudentsDialog() {
    final batchStudentIds = _batchStudents.map((s) => s['_id']).toSet();
    final availableStudents = _allStudents.where((s) => !batchStudentIds.contains(s['_id'])).toList();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddStudentsModal(
        batchId: widget.batchId,
        availableStudents: availableStudents,
        onAdded: _loadData,
      ),
    );
  }

  void _editMobile(Map student) {
    final controller = TextEditingController(text: student['mobile']);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Mobile Number'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Mobile Number'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final newMobile = controller.text.trim();
              if (newMobile.isEmpty) return;
              Navigator.pop(context);
              final res = await ApiService.updateStudentProfile(student['_id'], mobile: newMobile);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
                if (res['success']) _loadData();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showStudentDetails(Map student) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ImageUtils.getAvatarImage(student['profilePic'], radius: 40, defaultIcon: Icons.person, iconColor: Colors.black26),
            ),
            const SizedBox(height: 16),
            Text(student['name'] ?? 'Unknown', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Mobile Number', style: TextStyle(fontSize: 12, color: Colors.black54)),
                    Text(student['mobile'] ?? 'N/A', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Color(0xFF6366F1)),
                  onPressed: () {
                    Navigator.pop(context); // close details modal
                    _editMobile(student); // open edit dialog
                  },
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Branch', style: TextStyle(fontSize: 12, color: Colors.black54)), Text(student['branch'] ?? 'N/A', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))])),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Year', style: TextStyle(fontSize: 12, color: Colors.black54)), Text(student['year'] ?? 'N/A', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))])),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Session', style: TextStyle(fontSize: 12, color: Colors.black54)), Text(student['session'] ?? 'N/A', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))])),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Manage ${widget.batchName}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.black45),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _openAddStudentsDialog,
            icon: const Icon(Icons.add),
            label: const Text('Add Students to Batch'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
          ),
          const SizedBox(height: 16),
          const Text('Currently Enrolled:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
                : _batchStudents.isEmpty
                    ? const Center(child: Text('No students in this batch.', style: TextStyle(color: Colors.black45)))
                    : ListView.builder(
                        itemCount: _batchStudents.length,
                        itemBuilder: (context, index) {
                          final s = _batchStudents[index];
                          return ListTile(
                            onTap: () => _showStudentDetails(s),
                            leading: ImageUtils.getAvatarImage(s['profilePic'], defaultIcon: Icons.person, iconColor: Colors.black26),
                            title: Text(s['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(s['mobile'] ?? ''),
                            trailing: IconButton(
                              icon: const Icon(Icons.person_remove, color: Colors.redAccent),
                              onPressed: () => _removeStudent(s['_id']),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _AddStudentsModal extends StatefulWidget {
  final String batchId;
  final List<dynamic> availableStudents;
  final VoidCallback onAdded;

  const _AddStudentsModal({required this.batchId, required this.availableStudents, required this.onAdded});

  @override
  State<_AddStudentsModal> createState() => _AddStudentsModalState();
}

class _AddStudentsModalState extends State<_AddStudentsModal> {
  final Set<String> _selectedIds = {};
  List<dynamic> _filtered = [];
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filtered = widget.availableStudents;
  }

  void _filter(String query) {
    if (query.isEmpty) {
      setState(() => _filtered = widget.availableStudents);
    } else {
      final q = query.toLowerCase();
      setState(() {
        _filtered = widget.availableStudents.where((s) =>
            s['name'].toString().toLowerCase().contains(q) ||
            s['mobile'].toString().toLowerCase().contains(q) ||
            s['branch'].toString().toLowerCase().contains(q)).toList();
      });
    }
  }

  Future<void> _submit() async {
    if (_selectedIds.isEmpty) return;
    final res = await ApiService.addStudentsToBatch(widget.batchId, _selectedIds.toList());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
      if (res['success']) {
        widget.onAdded();
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Select Students to Add', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                IconButton(icon: const Icon(Icons.close, color: Colors.black45), onPressed: () => Navigator.pop(context)),
              ],
            ),
            TextField(
              controller: _searchController,
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: 'Search by name...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _filtered.isEmpty
                  ? const Center(child: Text('No students available.'))
                  : ListView.builder(
                      itemCount: _filtered.length,
                      itemBuilder: (context, index) {
                        final s = _filtered[index];
                        final isSelected = _selectedIds.contains(s['_id']);
                        return ListTile(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedIds.remove(s['_id']);
                              } else {
                                _selectedIds.add(s['_id']);
                              }
                            });
                          },
                          leading: isSelected ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary) : const Icon(Icons.circle_outlined, color: Colors.black26),
                          title: Text(s['name']),
                          subtitle: Text('${s['branch']} • ${s['mobile']}'),
                        );
                      },
                    ),
            ),
            ElevatedButton(
              onPressed: _selectedIds.isEmpty ? null : _submit,
              style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
              child: Text('Add ${_selectedIds.length} Students'),
            )
          ],
        ),
      ),
    );
  }
}
