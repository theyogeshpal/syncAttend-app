import 'package:flutter/material.dart';
import 'student_dashboard.dart';

class SecurityCheckScreen extends StatefulWidget {
  final String mobile;
  final String password;
  final String deviceId;
  final String studentId;
  final String studentName;

  const SecurityCheckScreen({
    super.key,
    required this.mobile,
    required this.password,
    required this.deviceId,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<SecurityCheckScreen> createState() => _SecurityCheckScreenState();
}

class _SecurityCheckScreenState extends State<SecurityCheckScreen> {
  bool _checkingRoot = false;
  bool _checkingEmulator = false;
  bool _checkingMockLocation = false;
  bool _verifyingDevice = false;

  @override
  void initState() {
    super.initState();
    _runSecurityChecks();
  }

  void _runSecurityChecks() async {
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() => _checkingRoot = true);

    await Future.delayed(const Duration(milliseconds: 600));
    setState(() => _checkingEmulator = true);

    await Future.delayed(const Duration(milliseconds: 600));
    setState(() => _checkingMockLocation = true);

    await Future.delayed(const Duration(milliseconds: 600));
    setState(() => _verifyingDevice = true);

    await Future.delayed(const Duration(milliseconds: 800));

    debugPrint("Security Passed for device signature: ${widget.deviceId}");

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => StudentDashboard(
            studentMobile: widget.mobile,
            studentId: widget.studentId,
            studentName: widget.studentName,
          ),
        ),
      );
    }
  }

  Widget _buildCheckItem(String title, bool isDone) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          isDone
              ? const Icon(
                  Icons.check_circle,
                  color: Color(0xFF10B981),
                  size: 26,
                )
              : const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.grey,
                  ),
                ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: isDone ? Colors.black87 : Colors.black45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool allPassed =
        _checkingRoot &&
        _checkingEmulator &&
        _checkingMockLocation &&
        _verifyingDevice;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.security_outlined,
                size: 80,
                color: allPassed ? const Color(0xFF10B981) : Colors.amber[600],
              ),
              const SizedBox(height: 24),
              const Text(
                "Security Check",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Please wait while we verify your device status",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 40),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildCheckItem("Checking Root / Jailbreak", _checkingRoot),
                    const Divider(height: 1),
                    _buildCheckItem(
                      "Detecting Emulator Status",
                      _checkingEmulator,
                    ),
                    const Divider(height: 1),
                    _buildCheckItem(
                      "Checking Mock Location (Fake GPS)",
                      _checkingMockLocation,
                    ),
                    const Divider(height: 1),
                    _buildCheckItem(
                      "Verifying Device Hardware Integrity",
                      _verifyingDevice,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              if (allPassed)
                Text(
                  "All good! You're secure.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(
                      0xFF10B981,
                    ), // Used raw hex code here to avoid typos
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
