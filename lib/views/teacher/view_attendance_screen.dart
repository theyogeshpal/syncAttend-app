import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'student_detail_sheet.dart';

class ViewAttendanceScreen extends StatefulWidget {
  final String batchId;
  final String batchName;

  const ViewAttendanceScreen({super.key, required this.batchId, required this.batchName});

  @override
  State<ViewAttendanceScreen> createState() => _ViewAttendanceScreenState();
}

class _ViewAttendanceScreenState extends State<ViewAttendanceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _present = [];
  List<dynamic> _absent = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAttendance();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAttendance() async {
    setState(() => _loading = true);
    final result = await ApiService.getAttendanceByBatch(widget.batchId);
    if (result['success'] && result['data'] != null) {
      setState(() {
        _present = result['data']['present'] ?? [];
        _absent = result['data']['absent'] ?? [];
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  List<dynamic> _filtered(List<dynamic> list) {
    if (_searchQuery.isEmpty) return list;
    return list.where((s) => s['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(widget.batchName,
            style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black54),
            onPressed: _loadAttendance,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Colors.black45,
          indicatorColor: Theme.of(context).colorScheme.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: [
            Tab(text: 'Present (${_present.length})'),
            Tab(text: 'Absent (${_absent.length})'),
          ],
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
          : Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search student...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      fillColor: const Color(0xFFF1F5F9),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildList(_filtered(_present), isPresent: true),
                      _buildList(_filtered(_absent), isPresent: false),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildList(List<dynamic> students, {required bool isPresent}) {
    if (students.isEmpty) {
      return Center(
        child: Text(isPresent ? 'No students present yet.' : 'All students are present!',
            style: const TextStyle(color: Colors.black45, fontSize: 14)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: students.length,
      itemBuilder: (context, index) {
        final s = students[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: isPresent ? const Color(0xFF10B981).withValues(alpha: 0.12) : Colors.red[50],
              child: Icon(Icons.person_outline,
                  color: isPresent ? const Color(0xFF10B981) : Colors.redAccent),
            ),
            title: Text(s['name'],
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
            subtitle: Text('Mobile: ${s['mobile']}',
                style: const TextStyle(fontSize: 12, color: Colors.black45)),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(s['checkInTime'] ?? '--:--',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.black87)),
                const SizedBox(height: 4),
                Text(isPresent ? 'Present' : 'Absent',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isPresent ? const Color(0xFF10B981) : Colors.redAccent,
                    )),
              ],
            ),
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => StudentDetailSheet(
                studentId: s['studentId'],
                studentName: s['name'],
              ),
            ),
          ),
        );
      },
    );
  }
}
