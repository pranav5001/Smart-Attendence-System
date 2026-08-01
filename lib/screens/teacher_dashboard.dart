import 'package:flutter/material.dart';
import '../main.dart';
import 'login_screen.dart';
import 'mark_attendance_screen.dart';

class TeacherDashboard extends StatelessWidget {
  const TeacherDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.face_retouching_natural, color: AppColors.blueGrayMid, size: 26),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Class Teacher Portal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('Face Detection Attendance Scanning • CS-A', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout, color: AppColors.blueGrayDark),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: const MarkAttendanceScreen(),
    );
  }
}
