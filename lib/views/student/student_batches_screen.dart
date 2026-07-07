import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import 'mark_attendance_screen.dart';

class StudentBatchesScreen extends StatefulWidget {
  final String studentId;
  const StudentBatchesScreen({super.key, required this.studentId});

  @override
  State<StudentBatchesScreen> createState() => _StudentBatchesScreenState();
}

class _StudentBatchesScreenState extends State<StudentBatchesScreen> {
  List<dynamic> _batches = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    setState(() => _loading = true);
    final batches = await ApiService.getStudentBatches(widget.studentId);
    setState(() { _batches = batches; _loading = false; });
  }

  void _showBatchDetailsDialog(dynamic batch) {
    final teacher = batch['teacherId'];
    final teacherName = teacher != null ? teacher['name'] ?? 'Teacher' : 'Teacher';
    final int studentCount = (batch['students'] as List?)?.length ?? 0;
    
    String createdDateStr = 'Unknown';
    if (batch['createdAt'] != null) {
      try {
        final DateTime dt = DateTime.parse(batch['createdAt']).toLocal();
        createdDateStr = DateFormat('dd MMM yyyy, hh:mm a').format(dt);
      } catch (e) {
        createdDateStr = 'Invalid Date';
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.info_rounded, color: Color(0xFF6366F1)),
              SizedBox(width: 8),
              Text('Batch Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow(Icons.book_rounded, 'Name', batch['name']),
              const SizedBox(height: 12),
              _detailRow(Icons.person_rounded, 'Teacher', teacherName),
              const SizedBox(height: 12),
              _detailRow(Icons.calendar_today_rounded, 'Created On', createdDateStr),
              const SizedBox(height: 12),
              _detailRow(Icons.people_alt_rounded, 'Total Enrolled', '$studentCount Students'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close', style: TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.black45),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87)),
            ],
          ),
        ),
      ],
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
        title: const Text('My Allocated Batches',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.black54), onPressed: _loadBatches),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
          : _batches.isEmpty
              ? const Center(child: Text('You are not enrolled in any batch yet.',
                  style: TextStyle(color: Colors.black45, fontSize: 14)))
              : RefreshIndicator(
                  onRefresh: _loadBatches,
                  color: const Color(0xFFEC4899),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _batches.length,
                    itemBuilder: (context, index) {
                      final batch = _batches[index];
                      final bool isLive = batch['isClassActive'] ?? false;
                      final teacher = batch['teacherId'];
                      final teacherName = teacher != null ? teacher['name'] ?? 'Teacher' : 'Teacher';

                      return Opacity(
                        opacity: isLive ? 1.0 : 0.55,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isLive ? const Color(0xFFEC4899) : const Color(0xFFE2E8F0),
                              width: isLive ? 1.5 : 1,
                            ),
                            boxShadow: isLive ? [BoxShadow(color: const Color(0xFFEC4899).withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4))] : [],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(batch['name'],
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                                ),
                                if (isLive)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEC4899).withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.circle, color: Color(0xFFEC4899), size: 8),
                                        SizedBox(width: 4),
                                        Text('LIVE', style: TextStyle(color: Color(0xFFBE185D), fontSize: 10, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(teacherName,
                                  style: const TextStyle(fontSize: 13, color: Colors.black54)),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.info_outline_rounded, color: Color(0xFF64748B)),
                                  onPressed: () => _showBatchDetailsDialog(batch),
                                ),
                                Icon(
                                  isLive ? Icons.gpp_maybe_outlined : Icons.lock_outline,
                                  color: isLive ? const Color(0xFFEC4899) : Colors.black38,
                                ),
                              ],
                            ),
                            onTap: () {
                              if (!isLive) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                  content: Text('This session has not started yet.'),
                                  backgroundColor: Colors.black87,
                                ));
                                return;
                              }
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => MarkAttendanceScreen(
                                  batchId: batch['_id'],
                                  batchName: batch['name'],
                                  studentId: widget.studentId,
                                ),
                              ));
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
