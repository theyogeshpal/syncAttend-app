import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/api_service.dart';
import '../../utils/image_utils.dart';

class TeacherAttendanceScreen extends StatefulWidget {
  final String batchId;
  final String batchName;
  final List<Map<String, dynamic>> students;

  const TeacherAttendanceScreen({
    super.key,
    required this.batchId,
    required this.batchName,
    required this.students,
  });

  @override
  State<TeacherAttendanceScreen> createState() => _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState extends State<TeacherAttendanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Daily tab state
  DateTime _selectedDate = DateTime.now();
  List<dynamic> _present = [];
  List<dynamic> _absent = [];
  bool _loadingDaily = true;
  String _searchQuery = '';

  // Monthly tab state
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  Map<String, dynamic> _monthlyMatrix = {};
  bool _loadingMonthly = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadDaily();
    _loadMonthly();
  }

  @override
  void dispose() { _tabController.dispose(); super.dispose(); }

  String get _dateStr => '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2,'0')}-${_selectedDate.day.toString().padLeft(2,'0')}';

  Future<void> _loadDaily() async {
    setState(() => _loadingDaily = true);
    final result = await ApiService.getAttendanceByBatch(widget.batchId, date: _dateStr);
    if (result['success'] && result['data'] != null) {
      setState(() {
        _present = result['data']['present'] ?? [];
        _absent = result['data']['absent'] ?? [];
        _loadingDaily = false;
      });
    } else {
      setState(() => _loadingDaily = false);
    }
  }

  Future<void> _loadMonthly() async {
    setState(() => _loadingMonthly = true);
    final result = await ApiService.getMonthlyAttendance(widget.batchId, month: _selectedMonth, year: _selectedYear);
    if (result['success'] && result['data'] != null) {
      setState(() { _monthlyMatrix = result['data']; _loadingMonthly = false; });
    } else {
      setState(() => _loadingMonthly = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context, initialDate: _selectedDate,
      firstDate: DateTime(2024), lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF10B981))),
        child: child!,
      ),
    );
    if (picked != null) { setState(() => _selectedDate = picked); _loadDaily(); }
  }

  void _openStudentDetail(Map<String, dynamic> student) {
    final Map<String, dynamic>? studentData = widget.students.where((st) => st['_id'] == student['studentId']).firstOrNull;
    final String? profilePic = studentData?['profilePic'];

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _StudentStatsSheet(
        studentId: student['studentId'].toString(),
        studentName: student['name'],
        batchId: widget.batchId,
        batchName: widget.batchName,
        profilePic: profilePic,
      ),
    );
  }

  Future<void> _removeStudent(Map<String, dynamic> student) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Student'),
        content: Text('Remove ${student['name']} from this batch?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirm == true) {
      final result = await ApiService.removeStudentFromBatch(widget.batchId, student['studentId'].toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message']),
          backgroundColor: result['success'] ? const Color(0xFF10B981) : Colors.redAccent,
          behavior: SnackBarBehavior.floating));
      _loadDaily();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.batchName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: const Color(0xFF1E293B), fontWeight: FontWeight.w800)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E293B), size: 20),
            onPressed: () => Navigator.pop(context)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF6366F1), unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: const Color(0xFF6366F1), indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [Tab(text: 'Daily'), Tab(text: 'Monthly Register')],
        ),
      ),
      body: TabBarView(controller: _tabController, children: [_dailyTab(), _monthlyTab()]),
    );
  }

  // ── DAILY TAB ──────────────────────────────────────────────────────────────
  Widget _dailyTab() {
    final filtered = (_present + _absent).where((s) =>
        s['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    return Column(children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          Expanded(child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search student...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              fillColor: const Color(0xFFF1F5F9), filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          )),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.calendar_today_rounded, size: 16, color: Color(0xFF6366F1)),
                const SizedBox(width: 6),
                Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))),
              ]),
            ),
          ),
        ]),
      ),
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          _chip('Present ${_present.length}', const Color(0xFF10B981)),
          const SizedBox(width: 10),
          _chip('Absent ${_absent.length}', const Color(0xFFEF4444)),
        ]),
      ),
      Expanded(
        child: _loadingDaily
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
            : filtered.isEmpty
                ? const Center(child: Text('No records for this date.', style: TextStyle(color: Colors.black45)))
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final s = filtered[i];
                      final bool isPresent = s['status'] == 'Present';
                      final Map<String, dynamic>? studentData = widget.students.where((st) => st['_id'] == s['studentId']).firstOrNull;
                      final String? profilePic = studentData?['profilePic'];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                            border: Border.all(color: const Color(0xFFE2E8F0))),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: isPresent ? const Color(0xFF10B981).withValues(alpha: 0.12) : const Color(0xFFEF4444).withValues(alpha: 0.12),
                            backgroundImage: ImageUtils.getImageProvider(profilePic),
                            child: (profilePic == null || profilePic.isEmpty) 
                              ? Icon(Icons.person_rounded, color: isPresent ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                              : null,
                          ),
                          title: Text(s['name'],
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                          subtitle: Text(isPresent ? 'Check-in: ${s['checkInTime']}' : 'Absent',
                              style: TextStyle(fontSize: 13,
                                  color: isPresent ? const Color(0xFF64748B) : const Color(0xFFEF4444))),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isPresent ? const Color(0xFF10B981).withValues(alpha: 0.1) : const Color(0xFFEF4444).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(isPresent ? 'Present' : 'Absent',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                                      color: isPresent ? const Color(0xFF10B981) : const Color(0xFFEF4444))),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.person_remove_rounded, size: 20, color: Color(0xFF94A3B8)),
                              onPressed: () => _removeStudent(s),
                              padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                            ),
                          ]),
                          onTap: () => _openStudentDetail(s),
                        ),
                      );
                    },
                  ),
      ),
    ]);
  }

  // ── MONTHLY TAB ────────────────────────────────────────────────────────────
  Widget _monthlyTab() {
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final matrix = (_monthlyMatrix['matrix'] as List?) ?? [];
    final daysInMonth = DateUtils.getDaysInMonth(_selectedYear, _selectedMonth);

    return Column(children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Monthly Register', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF1E293B))),
          Row(children: [
            _monthDropdown(months),
            const SizedBox(width: 8),
            _yearDropdown(),
          ]),
        ]),
      ),
      Expanded(
        child: _loadingMonthly
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
            : matrix.isEmpty
                ? const Center(child: Text('No data for this month.', style: TextStyle(color: Colors.black45)))
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        // Header row — day numbers
                        Row(children: [
                          const SizedBox(width: 120),
                          ...List.generate(daysInMonth, (i) => Container(
                            width: 32, height: 32, alignment: Alignment.center,
                            child: Text('${i+1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54)),
                          )),
                        ]),
                        const SizedBox(height: 4),
                        // Student rows
                        ...matrix.map((student) {
                          final days = Map<String, dynamic>.from(student['days'] ?? {});
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(children: [
                              SizedBox(width: 120,
                                child: Text(student['name'], overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87))),
                              ...List.generate(daysInMonth, (i) {
                                final day = i + 1;
                                String? status = days[day.toString()];
                                
                                final date = DateTime(_selectedYear, _selectedMonth, day);
                                final now = DateTime.now();
                                
                                if (status == null) {
                                  if (date.weekday == DateTime.sunday) {
                                    status = 'Sunday';
                                  } else if (date.isBefore(DateTime(now.year, now.month, now.day))) {
                                    status = 'Absent';
                                  }
                                }

                                return Container(
                                  width: 32, height: 32, margin: const EdgeInsets.symmetric(horizontal: 1),
                                  decoration: BoxDecoration(color: _statusColor(status), borderRadius: BorderRadius.circular(4)),
                                  alignment: Alignment.center,
                                  child: Text('$day', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold,
                                      color: status != null && status != 'No Class' ? Colors.white : Colors.black38)),
                                );
                              }),
                            ]),
                          );
                        }),
                        const SizedBox(height: 16),
                        _legend(),
                      ]),
                    ),
                  ),
      ),
    ]);
  }

  Widget _monthDropdown(List<String> months) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
    child: DropdownButtonHideUnderline(child: DropdownButton<int>(
      value: _selectedMonth,
      style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.bold),
      items: List.generate(12, (i) => DropdownMenuItem(value: i+1, child: Text(months[i]))),
      onChanged: (v) { setState(() => _selectedMonth = v!); _loadMonthly(); },
    )),
  );

  Widget _yearDropdown() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
    child: DropdownButtonHideUnderline(child: DropdownButton<int>(
      value: _selectedYear,
      style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.bold),
      items: [2024, 2025, 2026, 2027].map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
      onChanged: (v) { setState(() => _selectedYear = v!); _loadMonthly(); },
    )),
  );

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
  );

  Widget _legend() => Wrap(spacing: 12, runSpacing: 8, children: [
    _legendItem(const Color(0xFF10B981), 'Present'),
    _legendItem(const Color(0xFFEF4444), 'Absent'),
    _legendItem(const Color(0xFF8B5CF6), 'Holiday'),
    _legendItem(const Color(0xFFF97316), 'Sunday'),
    _legendItem(const Color(0xFFE2E8F0), 'No Class'),
  ]);

  Widget _legendItem(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 14, height: 14, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
  ]);

  Color _statusColor(String? status) {
    switch (status) {
      case 'Present': return const Color(0xFF10B981);
      case 'Absent': return const Color(0xFFEF4444);
      case 'Holiday': return const Color(0xFF8B5CF6);
      case 'Sunday': return const Color(0xFFF97316);
      default: return const Color(0xFFE2E8F0);
    }
  }
}

// ── STUDENT STATS BOTTOM SHEET ─────────────────────────────────────────────
class _StudentStatsSheet extends StatefulWidget {
  final String studentId;
  final String studentName;
  final String batchId;
  final String batchName;
  final String? profilePic;

  const _StudentStatsSheet({required this.studentId, required this.studentName, required this.batchId, required this.batchName, this.profilePic});

  @override
  State<_StudentStatsSheet> createState() => _StudentStatsSheetState();
}

class _StudentStatsSheetState extends State<_StudentStatsSheet> {
  Map<String, dynamic>? _stats;
  bool _loading = true;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await ApiService.getStudentBatchStats(widget.studentId, widget.batchId);
    setState(() { _stats = result['success'] ? result['data'] : null; _loading = false; });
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
    final dayMap = _stats != null ? (Map<String, dynamic>.from(_stats!['monthlyMap']?[monthKey] ?? {})) : <String, dynamic>{};
    final pct = double.tryParse(_stats?['percentage']?.toString() ?? '0') ?? 0.0;

    return DraggableScrollableSheet(
      initialChildSize: 0.85, maxChildSize: 0.95, minChildSize: 0.5,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
            : ListView(controller: controller, padding: const EdgeInsets.all(24), children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  ImageUtils.getAvatarImage(widget.profilePic, radius: 24, defaultIcon: Icons.person, iconColor: Colors.black26),
                  const SizedBox(width: 12),
                  Expanded(child: Text(widget.studentName,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)))),
                  IconButton(icon: const Icon(Icons.close_rounded, size: 24, color: Color(0xFF64748B)),
                      onPressed: () => Navigator.pop(context)),
                ]),
                const Divider(),
                const SizedBox(height: 12),

                // Stats row
                Row(children: [
                  _statBox('${_stats?['presentDays'] ?? 0}', 'Present', const Color(0xFF10B981)),
                  const SizedBox(width: 12),
                  _statBox('${_stats?['totalClassDays'] ?? 0}', 'Total Days', const Color(0xFF6366F1)),
                  const SizedBox(width: 12),
                  _statBox('${pct.toStringAsFixed(1)}%', 'Attendance',
                      pct >= 75 ? const Color(0xFF10B981) : const Color(0xFFEF4444)),
                ]),
                const SizedBox(height: 28),

                // Month/Year selector
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Monthly Ledger', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                  Row(children: [
                    _dropdownBox(months[_selectedMonth-1], months.asMap().entries.map((e) =>
                        DropdownMenuItem(value: e.key+1, child: Text(e.value, style: const TextStyle(fontSize: 13)))).toList(),
                        (v) => setState(() => _selectedMonth = v!)),
                    const SizedBox(width: 8),
                    _dropdownBox('$_selectedYear', [2024,2025,2026,2027].map((y) =>
                        DropdownMenuItem(value: y, child: Text('$y', style: const TextStyle(fontSize: 13)))).toList(),
                        (v) => setState(() => _selectedYear = v!)),
                  ]),
                ]),
                const SizedBox(height: 14),

                GridView.builder(
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  itemCount: daysInMonth,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7, crossAxisSpacing: 6, mainAxisSpacing: 6, childAspectRatio: 1.0),
                  itemBuilder: (_, index) {
                    final day = index + 1;
                    String? status = dayMap[day.toString()];

                    final date = DateTime(_selectedYear, _selectedMonth, day);
                    final now = DateTime.now();

                    if (status == null) {
                      if (date.weekday == DateTime.sunday) {
                        status = 'Sunday';
                      } else if (date.isBefore(DateTime(now.year, now.month, now.day))) {
                        status = 'Absent';
                      }
                    }

                    return Container(
                      decoration: BoxDecoration(color: _statusColor(status), borderRadius: BorderRadius.circular(6)),
                      alignment: Alignment.center,
                      child: Text('$day', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                          color: status != null && status != 'No Class' ? Colors.white : Colors.black38)),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Wrap(spacing: 12, runSpacing: 8, children: [
                  _legendItem(const Color(0xFF10B981), 'Present'),
                  _legendItem(const Color(0xFFEF4444), 'Absent'),
                  _legendItem(const Color(0xFF8B5CF6), 'Holiday'),
                  _legendItem(const Color(0xFFF97316), 'Sunday'),
                  _legendItem(const Color(0xFFE2E8F0), 'No Class'),
                ]),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
      child: DropdownButtonHideUnderline(child: DropdownButton<T>(
        value: null, hint: Text(display, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
        items: items, onChanged: onChanged,
      )),
    );

  Widget _legendItem(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
  ]);
}
