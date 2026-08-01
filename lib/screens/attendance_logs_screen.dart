import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../main.dart';
import '../services/api_service.dart';

class AttendanceLogsScreen extends StatefulWidget {
  const AttendanceLogsScreen({super.key});

  @override
  State<AttendanceLogsScreen> createState() => _AttendanceLogsScreenState();
}

class _AttendanceLogsScreenState extends State<AttendanceLogsScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _stats = {
    'total_students': 0,
    'present_today': 0,
    'absent_today': 0,
    'attendance_rate': 0.0,
    'total_sessions': 0,
  };
  List<dynamic> _logs = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final stats = await ApiService.getDashboardStats();
    final logs = await ApiService.getAttendanceLogs();
    if (mounted) {
      setState(() {
        _stats = stats;
        _logs = logs;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator(color: AppColors.blueGrayMid))
        : RefreshIndicator(
            onRefresh: _loadData,
            color: AppColors.blueGrayMid,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Attendance Overview',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.blueGrayDark,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Stat Cards Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.6,
                    children: [
                      _StatCard(
                        title: 'Total Students',
                        value: '${_stats['total_students']}',
                        icon: Icons.groups,
                        color: AppColors.blueGrayMid,
                      ),
                      _StatCard(
                        title: 'Present Today',
                        value: '${_stats['present_today']}',
                        icon: Icons.check_circle,
                        color: AppColors.successGreen,
                      ),
                      _StatCard(
                        title: 'Absent Today',
                        value: '${_stats['absent_today']}',
                        icon: Icons.cancel,
                        color: AppColors.warningOrange,
                      ),
                      _StatCard(
                        title: 'Attendance Rate',
                        value: '${_stats['attendance_rate']}%',
                        icon: Icons.pie_chart,
                        color: AppColors.blueGrayDark,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Attendance Logs',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.blueGrayDark,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: AppColors.blueGrayMid),
                        onPressed: _loadData,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (_logs.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'No attendance records found in system.\nTeacher sessions will log present students here in real-time.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _logs.length,
                      itemBuilder: (context, index) {
                        final log = _logs[index];
                        final rawTime = log['marked_at'];
                        String formattedTime = 'N/A';
                        if (rawTime != null) {
                          try {
                            final dt = DateTime.parse(rawTime);
                            formattedTime = DateFormat('MMM d, yyyy • h:mm:ss a').format(dt.toLocal());
                          } catch (_) {}
                        }


                        final confPct = ((log['confidence'] ?? 1.0) * 100).toStringAsFixed(1);

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.blueGrayLight.withOpacity(0.5),
                              child: const Icon(Icons.person, color: AppColors.blueGrayDark),
                            ),
                            title: Text(
                              log['full_name'] ?? 'Unknown Student',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              'Roll: ${log['roll_number'] ?? 'N/A'} • Sec: ${log['class_section'] ?? 'CS-A'}\nTime: $formattedTime',
                            ),
                            isThreeLine: true,
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.successGreen.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'PRESENT',
                                    style: TextStyle(
                                      color: AppColors.successGreen,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$confPct% match',
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.blueGrayLight, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
              ),
              Icon(icon, color: color, size: 22),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
