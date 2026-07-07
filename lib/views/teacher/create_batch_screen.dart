import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class CreateBatchScreen extends StatefulWidget {
  final String teacherId;
  const CreateBatchScreen({super.key, required this.teacherId});

  @override
  State<CreateBatchScreen> createState() => CreateBatchScreenState();
}

class CreateBatchScreenState extends State<CreateBatchScreen> {
  final _batchNameController = TextEditingController();
  String? _filterBranch;
  String _filterYear = '1st Year';
  String? _filterSession;

  List<String> _branches = [];
  final List<String> _years = ['1st Year', '2nd Year', '3rd Year'];
  List<String> _sessions = [];

  List<dynamic> _students = [];
  final List<String> _selectedIds = [];
  bool _loadingStudents = false;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndStudents();
  }

  Future<void> _loadSettingsAndStudents() async {
    setState(() => _loadingStudents = true);
    final settings = await ApiService.getSettings();
    _branches = List<String>.from(settings['branches'] ?? []);
    _sessions = List<String>.from(settings['sessions'] ?? []);

    if (_branches.isEmpty) _branches = ['CSE', 'IT', 'ECE', 'ME', 'CE'];
    if (_sessions.isEmpty) _sessions = ['2024-2025', '2025-2026'];

    _filterBranch = _branches.first;
    _filterSession = _sessions.first;
    
    await _fetchStudents();
  }

  Future<void> reloadSettingsAndStudents() async {
    if (!mounted) return;
    await _loadSettingsAndStudents();
  }

  Future<void> _fetchStudents() async {
    setState(() { _loadingStudents = true; _selectedIds.clear(); });
    final students = await ApiService.getStudentsByFilter(
      branch: _filterBranch ?? '', year: _filterYear, session: _filterSession ?? '',
    );
    setState(() { _students = students; _loadingStudents = false; });
  }

  Future<void> _handleCreateBatch() async {
    final name = _batchNameController.text.trim();
    if (name.isEmpty) {
      _showSnack('Please enter a batch name!', Colors.redAccent);
      return;
    }
    if (_selectedIds.isEmpty) {
      _showSnack('Select at least one student.', Colors.amber);
      return;
    }

    setState(() => _creating = true);
    final result = await ApiService.createBatch(
      name: name,
      teacherId: widget.teacherId,
      studentIds: _selectedIds,
    );
    setState(() => _creating = false);

    if (!mounted) return;
    if (result['success']) {
      _showSnack('Batch "$name" created with ${_selectedIds.length} students!', const Color(0xFF10B981));
      _batchNameController.clear();
      setState(() => _selectedIds.clear());
    } else {
      _showSnack(result['message'], Colors.redAccent);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Create Course Batch'),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              padding: const EdgeInsets.all(20),
              child: TextField(
                controller: _batchNameController,
                decoration: const InputDecoration(
                  labelText: 'Batch Name (e.g., Data Structures - A)',
                  prefixIcon: Icon(Icons.edit_calendar_outlined),
                ),
              ),
            ),

            Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Filter Student Pool',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black54)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (_filterBranch != null)
                        Expanded(child: _filterDropdown(_filterBranch!, _branches,
                            (v) { setState(() => _filterBranch = v!); _fetchStudents(); })),
                      const SizedBox(width: 8),
                      Expanded(child: _filterDropdown(_filterYear, _years,
                          (v) { setState(() => _filterYear = v!); _fetchStudents(); })),
                      const SizedBox(width: 8),
                      if (_filterSession != null)
                        Expanded(child: _filterDropdown(_filterSession!, _sessions,
                            (v) { setState(() => _filterSession = v!); _fetchStudents(); })),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: _loadingStudents
                  ? const Center(child: CircularProgressIndicator())
                  : _students.isEmpty
                      ? Center(child: Text('No students found for selected filters.',
                          style: TextStyle(color: Colors.grey[500], fontSize: 14)))
                      : Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${_students.length} students found', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                                  TextButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        if (_selectedIds.length == _students.length) {
                                          _selectedIds.clear(); // Deselect all
                                        } else {
                                          _selectedIds.clear();
                                          for (var s in _students) {
                                            _selectedIds.add(s['_id']);
                                          }
                                        }
                                      });
                                    },
                                    icon: Icon(_selectedIds.length == _students.length ? Icons.deselect : Icons.select_all, size: 18),
                                    label: Text(_selectedIds.length == _students.length ? 'Deselect All' : 'Select All'),
                                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.primary),
                                  )
                                ],
                              ),
                            ),
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: _students.length,
                                itemBuilder: (context, index) {
                                  final s = _students[index];
                                  final String id = s['_id'];
                                  final bool selected = _selectedIds.contains(id);
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: selected ? Theme.of(context).colorScheme.primary : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: CheckboxListTile(
                                      activeColor: Theme.of(context).colorScheme.primary,
                                      title: Text(s['name'],
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                                      subtitle: Text('${s['branch']} • ${s['year']} • ${s['mobile']}',
                                          style: const TextStyle(fontSize: 12, color: Colors.black45)),
                                      value: selected,
                                      onChanged: (_) => setState(() {
                                        selected ? _selectedIds.remove(id) : _selectedIds.add(id);
                                      }),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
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
                child: ElevatedButton(
                  onPressed: _creating ? null : _handleCreateBatch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _creating
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('SAVE BATCH (${_selectedIds.length} SELECTED)',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown(String value, List<String> items, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.bold),
          items: items.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
