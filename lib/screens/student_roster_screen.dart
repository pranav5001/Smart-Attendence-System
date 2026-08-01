import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_service.dart';

class StudentRosterScreen extends StatefulWidget {
  const StudentRosterScreen({super.key});

  @override
  State<StudentRosterScreen> createState() => _StudentRosterScreenState();
}

class _StudentRosterScreenState extends State<StudentRosterScreen> {
  bool _isLoading = true;
  List<dynamic> _students = [];
  List<dynamic> _filteredStudents = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRoster();
    _searchController.addListener(_filterRoster);
  }

  Future<void> _loadRoster() async {
    setState(() => _isLoading = true);
    final data = await ApiService.getStudentRoster();
    if (mounted) {
      setState(() {
        _students = data;
        _filteredStudents = data;
        _isLoading = false;
      });
    }
  }

  void _filterRoster() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredStudents = _students;
      } else {
        _filteredStudents = _students.where((s) {
          final name = (s['full_name'] ?? '').toString().toLowerCase();
          final roll = (s['roll_number'] ?? '').toString().toLowerCase();
          final sec = (s['class_section'] ?? '').toString().toLowerCase();
          return name.contains(query) || roll.contains(query) || sec.contains(query);
        }).toList();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator(color: AppColors.blueGrayMid))
        : RefreshIndicator(
            onRefresh: _loadRoster,
            color: AppColors.blueGrayMid,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Enrolled Student Roster',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.blueGrayDark,
                        ),
                      ),
                      Chip(
                        backgroundColor: AppColors.blueGrayLight,
                        label: Text(
                          'Total: ${_students.length}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.blueGrayDark),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Search Bar
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name, roll number, or section...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.blueGrayMid),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.blueGrayLight),
                      ),
                      filled: true,
                      fillColor: AppColors.cardBg,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Expanded(
                    child: _filteredStudents.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.people_outline, size: 54, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text(
                                  _searchController.text.isEmpty
                                      ? 'No students registered yet.\nTeachers can add students from the Teacher Dashboard.'
                                      : 'No students matching "${_searchController.text}"',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _filteredStudents.length,
                            itemBuilder: (context, index) {
                              final student = _filteredStudents[index];
                              final hasFace = student['has_face_registered'] == true;
                              final photoUrl = student['photo_path'] ?? '';

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                elevation: 1,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.blueGrayMid,
                                    backgroundImage: photoUrl.isNotEmpty
                                        ? NetworkImage('${ApiService.baseUrl}$photoUrl')
                                        : null,
                                    child: photoUrl.isEmpty
                                        ? Text(
                                            (student['full_name'] ?? 'S').substring(0, 1).toUpperCase(),
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                          )
                                        : null,
                                  ),
                                  title: Text(
                                    student['full_name'] ?? 'Unknown',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'Roll Number: ${student['roll_number']}\nSection: ${student['class_section'] ?? 'CS-A'}',
                                  ),
                                  isThreeLine: true,
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: hasFace
                                          ? AppColors.blueGrayMid.withOpacity(0.15)
                                          : Colors.orange.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          hasFace ? Icons.face : Icons.warning_amber,
                                          size: 14,
                                          color: hasFace ? AppColors.blueGrayDark : Colors.orange,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          hasFace ? '128-d Vector' : 'No Vector',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: hasFace ? AppColors.blueGrayDark : Colors.orange.shade800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
  }
}
