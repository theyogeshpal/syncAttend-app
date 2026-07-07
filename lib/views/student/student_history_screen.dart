import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class StudentHistoryScreen extends StatefulWidget {
  final String studentId;
  const StudentHistoryScreen({super.key, required this.studentId});

  @override
  State<StudentHistoryScreen> createState() => _StudentHistoryScreenState();
}

class _StudentHistoryScreenState extends State<StudentHistoryScreen> {
  List<dynamic> _batches = [];
  String? _selectedBatchId;
  bool _loadingBatches = true;

  Map<String, dynamic>? _stats;
  bool _loadingStats = false;

  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  @override
  void initState() { super.initState(); _loadBatches(); }

  Future<void> _loadBatches() async {
    setState(() => _loadingBatches = true);
    final b = await ApiService.getStudentBatches(widget.studentId);
    setState(() {
      _batches = b;
      _loadingBatches = false;
      if (b.isNotEmpty) {
        _selectedBatchId = b[0]['_id'];
        _loadStats();
      }
    });
  }

  Future<void> _loadStats() async {
    if (_selectedBatchId == null) return;
    setState(() => _loadingStats = true);
    final result = await ApiService.getStudentBatchStats(widget.studentId, _selectedBatchId!);
    setState(() { _stats = result['success'] ? result['data'] : null; _loadingStats = false; });
  }

  Color _statusColor(String? s) {
    switch (s) {
      case 'Present': return const Color(0xFF10B981);
      case 'Absent': return const Color(0xFFEF4444);
      case 'Holiday': return const Color(0xFF8B5CF6);
      case 'Sunday': return const Color(0xFFF97316);
      default: return const Color(0xFFE2E8F0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final daysInMonth = DateUtils.getDaysInMonth(_selectedYear, _selectedMonth);
    final monthKey = '$_selectedYear-${_selectedMonth.toString().padLeft(2,'0')}';
    final dayMap = _stats != null ? Map<String, dynamic>.from(_stats!['monthlyMap']?[monthKey] ?? {}) : <String, dynamic>{};
    final pct = double.tryParse(_stats?['percentage']?.toString() ?? '0') ?? 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0, automaticallyImplyLeading: false,
        title: const Text('Attendance History',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: _loadingBatches
          ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
          : _batches.isEmpty
              ? const Center(child: Text('You are not enrolled in any batch yet.', style: TextStyle(color: Colors.black45)))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    // Batch selector
                    const Text('Select Batch', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0))),
                      child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                        value: _selectedBatchId,
                        isExpanded: true,
                        items: _batches.map((b) => DropdownMenuItem<String>(
                            value: b['_id'], child: Text(b['name'],
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)))).toList(),
                        onChanged: (v) {
                          setState(() { _selectedBatchId = v; });
                          _loadStats();
                        },
                      )),
                    ),
                    const SizedBox(height: 20),

                    if (_loadingStats)
                      Center(child: Padding(padding: const EdgeInsets.all(30),
                          child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary)))
                    else if (_stats != null) ...[
                      // Stats summary
                      Row(children: [
                        _statBox('${_stats!['presentDays']}', 'Present', const Color(0xFF10B981)),
                        const SizedBox(width: 10),
                        _statBox('${_stats!['totalClassDays']}', 'Total Days', Colors.blue),
                        const SizedBox(width: 10),
                        _statBox('${pct.toStringAsFixed(1)}%', 'Attendance',
                            pct >= 75 ? const Color(0xFF10B981) : Colors.redAccent),
                      ]),
                      const SizedBox(height: 22),

                      // Month/Year filter
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('Monthly Register', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                        Row(children: [
                          _dropdownBox(months[_selectedMonth-1],
                              List.generate(12, (i) => DropdownMenuItem(value: i+1,
                                  child: Text(months[i], style: const TextStyle(fontSize: 13)))),
                              (v) { setState(() => _selectedMonth = v!); }),
                          const SizedBox(width: 8),
                          _dropdownBox('$_selectedYear',
                              [2024,2025,2026,2027].map((y) => DropdownMenuItem(value: y,
                                  child: Text('$y', style: const TextStyle(fontSize: 13)))).toList(),
                              (v) { setState(() => _selectedYear = v!); }),
                        ]),
                      ]),
                      const SizedBox(height: 14),

                      // Calendar grid
                      GridView.builder(
                        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                        itemCount: daysInMonth,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.0),
                        itemBuilder: (_, index) {
                          final day = index + 1;
                          String? status = dayMap[day.toString()];
                          
                          final date = DateTime(_selectedYear, _selectedMonth, day);
                          final now = DateTime.now();
                          
                          if (status == null) {
                            if (date.weekday == DateTime.sunday) {
                              status = 'Sunday';
                            } else if (date.isBefore(DateTime(now.year, now.month, now.day))) {
                              status = 'Absent'; // Assume absent if past day and no record
                            }
                          }

                          return Container(
                            decoration: BoxDecoration(color: _statusColor(status), borderRadius: BorderRadius.circular(8)),
                            alignment: Alignment.center,
                            child: Text('$day', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                                color: status != null && status != 'No Class' ? Colors.white : Colors.black38)),
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // Legend
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0))),
                        child: Wrap(spacing: 14, runSpacing: 10, children: [
                          _legendItem(const Color(0xFF10B981), 'Present'),
                          _legendItem(const Color(0xFFEF4444), 'Absent'),
                          _legendItem(const Color(0xFF8B5CF6), 'Holiday'),
                          _legendItem(const Color(0xFFF97316), 'Sunday'),
                          _legendItem(const Color(0xFFE2E8F0), 'No Class'),
                        ]),
                      ),
                    ],
                  ]),
                ),
    );
  }

  Widget _statBox(String val, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Column(children: [
        Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
      ]),
    ),
  );

  Widget _dropdownBox<T>(String display, List<DropdownMenuItem<T>> items, ValueChanged<T?> onChanged) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
      child: DropdownButtonHideUnderline(child: DropdownButton<T>(
        value: null,
        hint: Text(display, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
        items: items, onChanged: onChanged,
      )),
    );

  Widget _legendItem(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 14, height: 14, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500)),
  ]);
}
