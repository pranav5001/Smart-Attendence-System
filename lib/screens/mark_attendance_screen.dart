import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../services/api_service.dart';

class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({super.key});

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  final int _sessionId = 101;
  final ImagePicker _picker = ImagePicker();

  bool _isScanning = false;
  Uint8List? _lastFrameBytes;
  List<Map<String, dynamic>> _matchedStudents = [];
  String _statusMessage = 'Ready to scan classroom faces';

  Future<void> _captureAndMark(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();
      setState(() {
        _lastFrameBytes = bytes;
        _isScanning = true;
        _statusMessage = 'Analyzing frame with facial recognition model...';
      });

      final result = await ApiService.markAttendance(
        sessionId: _sessionId,
        imageBytes: bytes,
        filename: file.name,
      );

      final List marked = result['marked_present'] ?? [];

      setState(() {
        _isScanning = false;
        if (marked.isEmpty) {
          _statusMessage = 'No matching enrolled face found in frame. Try retaking snapshot.';
        } else {
          _statusMessage = 'Success! Matched ${marked.length} student(s).';
          for (var item in marked) {
            if (!_matchedStudents.any((s) => s['student_id'] == item['student_id'])) {
              _matchedStudents.insert(0, Map<String, dynamic>.from(item));
            }
          }
        }
      });
    } catch (e) {
      setState(() {
        _isScanning = false;
        _statusMessage = 'Scan failed: ${e.toString().replaceAll("Exception: ", "")}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Session Info Header Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: AppColors.blueGrayDark,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.greenAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'ACTIVE SESSION #$_sessionId',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Class Section: CS-A • ${DateFormat("EEE, MMM d, yyyy • h:mm:ss a").format(DateTime.now())}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),

                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: Colors.greenAccent, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'Present: ${_matchedStudents.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Scanner Frame Box
                Container(
                  height: 240,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.blueGrayLight, width: 2),
                    image: _lastFrameBytes != null
                        ? DecorationImage(image: MemoryImage(_lastFrameBytes!), fit: BoxFit.cover)
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_lastFrameBytes == null)
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.center_focus_strong, size: 64, color: AppColors.blueGrayMid.withOpacity(0.6)),
                            const SizedBox(height: 12),
                            Text(
                              _statusMessage,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                            ),
                          ],
                        ),
                      if (_isScanning)
                        Container(
                          color: Colors.black45,
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: Colors.white),
                              SizedBox(height: 12),
                              Text(
                                'Matching face encodings against DB...',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Camera Scan Actions
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.blueGrayMid,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isScanning ? null : () => _captureAndMark(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Capture Frame'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.blueGrayDark,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.blueGrayMid),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isScanning ? null : () => _captureAndMark(ImageSource.gallery),
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Upload Frame'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Live Matched Students List
                const Text(
                  'Live Recognized Attendance Feed',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.blueGrayDark,
                  ),
                ),
                const SizedBox(height: 10),

                if (_matchedStudents.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No students marked present yet for this session.\nPoint camera at students or upload snapshot to begin recognition.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _matchedStudents.length,
                    itemBuilder: (context, index) {
                      final item = _matchedStudents[index];
                      final conf = (item['confidence'] * 100).toStringAsFixed(1);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.blueGrayLight,
                            child: Text(
                              item['name'].substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.blueGrayDark,
                              ),
                            ),
                          ),
                          title: Text(
                            item['name'],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('Roll: ${item['roll_number']}'),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.successGreen.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.successGreen.withOpacity(0.4)),
                            ),
                            child: Text(
                              '$conf% Match',
                              style: const TextStyle(
                                color: AppColors.successGreen,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
