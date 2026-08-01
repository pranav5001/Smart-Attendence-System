import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../services/api_service.dart';

class StudentRegistrationScreen extends StatefulWidget {
  const StudentRegistrationScreen({super.key});

  @override
  State<StudentRegistrationScreen> createState() => _StudentRegistrationScreenState();
}

class _StudentRegistrationScreenState extends State<StudentRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rollController = TextEditingController();
  final _nameController = TextEditingController();
  final _classController = TextEditingController(text: 'CS-A');

  Uint8List? _imageBytes;
  String? _imageName;
  bool _isSubmitting = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _imageName = file.name;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please capture or select a face photo for registration.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final res = await ApiService.registerStudent(
        rollNumber: _rollController.text.trim(),
        name: _nameController.text.trim(),
        classSection: _classController.text.trim(),
        imageBytes: _imageBytes!,
        filename: _imageName ?? 'face.jpg',
      );

      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: AppColors.successGreen),
                SizedBox(width: 8),
                Text('Student Registered'),
              ],
            ),
            content: Text(
              'Successfully registered ${res["name"]} (${res["roll_number"]}) with 128-d face embedding vector.',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.blueGrayMid),
                onPressed: () {
                  Navigator.pop(context);
                  _resetForm();
                },
                child: const Text('Register Another', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _resetForm() {
    _rollController.clear();
    _nameController.clear();
    setState(() {
      _imageBytes = null;
      _imageName = null;
    });
  }

  @override
  void dispose() {
    _rollController.dispose();
    _nameController.dispose();
    _classController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Register New Student',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.blueGrayDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Capture baseline face image for biometric attendance match.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 24),
            // Photo capture area
            Center(
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.blueGrayMid, width: 2),
                      image: _imageBytes != null
                          ? DecorationImage(
                              image: MemoryImage(_imageBytes!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: _imageBytes == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.face, size: 54, color: AppColors.blueGrayMid),
                              SizedBox(height: 4),
                              Text('No Photo', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          )
                        : null,
                  ),
                  CircleAvatar(
                    backgroundColor: AppColors.blueGrayDark,
                    radius: 22,
                    child: PopupMenuButton<ImageSource>(
                      icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      onSelected: _pickImage,
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: ImageSource.camera,
                          child: Row(
                            children: [
                              Icon(Icons.camera, color: AppColors.blueGrayDark),
                              SizedBox(width: 8),
                              Text('Take Photo'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: ImageSource.gallery,
                          child: Row(
                            children: [
                              Icon(Icons.photo_library, color: AppColors.blueGrayDark),
                              SizedBox(width: 8),
                              Text('Choose from Gallery'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            // Text inputs
            TextFormField(
              controller: _rollController,
              decoration: InputDecoration(
                labelText: 'Roll Number',
                hintText: 'e.g. CS-2026-001',
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: AppColors.cardBg,
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Roll number is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Full Name',
                hintText: 'e.g. John Doe',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: AppColors.cardBg,
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Full name is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _classController,
              decoration: InputDecoration(
                labelText: 'Class / Section',
                prefixIcon: const Icon(Icons.class_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: AppColors.cardBg,
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Class section is required' : null,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blueGrayDark,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              onPressed: _isSubmitting ? null : _submitRegistration,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.how_to_reg),
              label: Text(
                _isSubmitting ? 'Processing Face Embeddings...' : 'Register Student & Save Embedding',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
