import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'create_batch_screen.dart';
import 'manage_batch_sheet.dart';
import 'teacher_attendance_screen.dart';

class TeacherBatchesScreen extends StatefulWidget {
  final String teacherId;
  const TeacherBatchesScreen({super.key, required this.teacherId});

  @override
  State<TeacherBatchesScreen> createState() => _TeacherBatchesScreenState();
}

class _TeacherBatchesScreenState extends State<TeacherBatchesScreen> {
  List<dynamic> _batches = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    final b = await ApiService.getTeacherBatches(widget.teacherId);
    if (!mounted) return;
    setState(() {
      _batches = b;
      _loading = false;
    });
  }

  Future<void> _deleteBatch(Map batch) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Batch'),
        content: Text('Delete "${batch['name']}" and all its attendance records?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final result = await ApiService.deleteBatch(batch['_id']);
      _snack(result['message'], result['success'] ? const Color(0xFF10B981) : Colors.redAccent);
      _load();
    }
  }

  Future<void> _editBatch(Map batch) async {
    final TextEditingController nameController = TextEditingController(text: batch['name']);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Batch Name'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Batch Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save', style: TextStyle(color: Color(0xFF10B981))),
          ),
        ],
      ),
    );

    if (confirm == true && nameController.text.trim().isNotEmpty && nameController.text.trim() != batch['name']) {
      final result = await ApiService.editBatch(batch['_id'], nameController.text.trim());
      _snack(result['message'], result['success'] ? const Color(0xFF10B981) : Colors.redAccent);
      if (result['success']) {
        _load();
      }
    }
  }

  void _snack(String msg, Color color) {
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
        surfaceTintColor: Colors.transparent,
        title: Text('All Batches', style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: const Color(0xFF1E293B), fontWeight: FontWeight.w800,
        )),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
          : RefreshIndicator(
              onRefresh: _load,
              color: const Color(0xFF6366F1),
              child: _batches.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.7,
                        alignment: Alignment.center,
                        child: _empty(),
                      ),
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      itemCount: _batches.length,
                      itemBuilder: (context, index) {
                        return _batchCard(_batches[index]);
                      },
                    ),
            ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFFEC4899)]),
          boxShadow: [
            BoxShadow(color: const Color(0xFF6366F1).withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))
          ]
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CreateBatchScreen(teacherId: widget.teacherId)),
            ).then((_) => _load());
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          highlightElevation: 0,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text('Create New Batch', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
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
            color: isActive ? const Color(0xFFEC4899).withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6)
          )
        ],
        border: Border.all(color: isActive ? const Color(0xFFEC4899).withValues(alpha: 0.5) : Colors.transparent, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12)
              ),
              child: const Icon(Icons.class_rounded, color: Color(0xFF6366F1), size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(batch['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                const SizedBox(height: 4),
                Text('$count students enrolled', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
              ],
            )),
            if (isActive) _liveBadge(),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF94A3B8)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                      child: ManageBatchSheet(batchId: batch['_id'], batchName: batch['name']),
                    ),
                  ).then((_) => _load());
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'manage', child: Row(children: [Icon(Icons.people_rounded, size: 20), SizedBox(width: 12), Text('Manage Students')])),
                const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_rounded, size: 20), SizedBox(width: 12), Text('Edit')])),
                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_rounded, color: Colors.redAccent, size: 20), SizedBox(width: 12), Text('Delete', style: TextStyle(color: Colors.redAccent))])),
              ],
            )
          ]),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TeacherAttendanceScreen(
                    batchId: batch['_id'],
                    batchName: batch['name'],
                    students: List<Map<String, dynamic>>.from(batch['students'] ?? []),
                  ),
                ),
              ),
              icon: const Icon(Icons.analytics_rounded, size: 18),
              label: const Text('View Attendance History', style: TextStyle(fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _liveBadge() => Container(
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFEC4899).withValues(alpha: 0.15), 
      borderRadius: BorderRadius.circular(20)
    ),
    child: const Row(children: [
      Icon(Icons.sensors_rounded, color: Color(0xFFEC4899), size: 14), 
      SizedBox(width: 4),
      Text('LIVE', style: TextStyle(color: Color(0xFFEC4899), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
    ]),
  );

  Widget _empty() => Container(
        padding: const EdgeInsets.all(40),
        alignment: Alignment.center,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 10))]),
            child: const Icon(Icons.folder_open_rounded, size: 60, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 24),
          const Text('No batches yet', style: TextStyle(fontSize: 18, color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Tap + to create a new batch', style: TextStyle(fontSize: 14, color: Color(0xFF64748B))),
        ]),
      );
}
