import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_service.dart';
import 'teacher_dashboard.dart';
import 'manager_dashboard.dart';

enum UserRole { teacher, manager }

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void _handleProfileTap(BuildContext context, UserRole role) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _PinDialog(
        role: role,
        onSuccess: () {
          Navigator.of(context).pop(); // close dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Welcome, ${role == UserRole.teacher ? "Class Teacher" : "Manager"}!',
              ),
              backgroundColor: AppColors.blueGrayDark,
              duration: const Duration(seconds: 2),
            ),
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => role == UserRole.teacher
                  ? const TeacherDashboard()
                  : const ManagerDashboard(),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.blueGrayLight.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.face_retouching_natural,
                    size: 64,
                    color: AppColors.blueGrayMid,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Face Sync',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: AppColors.blueGrayDark,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Smart Attendance Management System',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 48),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ProfileCard(
                      icon: Icons.school_rounded,
                      label: 'Class Teacher',
                      subtitle: 'Mark Attendance & Register',
                      onTap: () => _handleProfileTap(context, UserRole.teacher),
                    ),
                    const SizedBox(width: 20),
                    _ProfileCard(
                      icon: Icons.admin_panel_settings_rounded,
                      label: 'Manager',
                      subtitle: 'Roster & Analytics',
                      onTap: () => _handleProfileTap(context, UserRole.manager),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 155,
        height: 180,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.blueGrayLight, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.blueGrayMid,
              child: Icon(icon, size: 30, color: Colors.white),
            ),
            const SizedBox(height: 14),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppColors.blueGrayDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  final UserRole role;
  final VoidCallback onSuccess;

  const _PinDialog({
    required this.role,
    required this.onSuccess,
  });

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _pinController = TextEditingController();
  String? _error;
  bool _isLoading = false;

  Future<void> _submit() async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty) {
      setState(() => _error = 'Please enter PIN.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final roleStr = widget.role == UserRole.teacher ? 'teacher' : 'manager';
    final ok = await ApiService.verifyPin(roleStr, pin);

    if (mounted) {
      setState(() => _isLoading = false);
      if (ok) {
        widget.onSuccess();
      } else {
        setState(() => _error = 'Incorrect PIN. Default: 1234 (Teacher), 5678 (Manager)');
      }
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel =
        widget.role == UserRole.teacher ? 'Class Teacher' : 'Manager';
    final defaultPinHint = widget.role == UserRole.teacher ? '1234' : '5678';

    return AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Enter PIN — $roleLabel',
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.blueGrayDark,
        ),
      ),
      content: TextField(
        controller: _pinController,
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: 4,
        autofocus: true,
        style: const TextStyle(fontSize: 16, letterSpacing: 4, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
        onChanged: (val) {
          if (val.length == 4) {
            _submit();
          }
        },
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: '••••',
          errorText: _error,
          counterText: '',
          filled: true,
          fillColor: AppColors.cardBg,
          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.blueGrayLight),
          ),
        ),
      ),


      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.blueGrayMid,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text('Login'),
        ),
      ],
    );
  }
}
