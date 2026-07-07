import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/api_service.dart';

class MarkAttendanceScreen extends StatefulWidget {
  final String batchId;
  final String batchName;
  final String studentId;

  const MarkAttendanceScreen({
    super.key,
    required this.batchId,
    required this.batchName,
    required this.studentId,
  });

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  bool _isScanning = false;
  String _statusMessage = 'Ready to verify presence';
  IconData _statusIcon = Icons.location_searching_outlined;
  Color _statusColor = Colors.blue;
  bool _alreadyMarked = false;

  Future<void> _verifyAndMark() async {
    setState(() {
      _isScanning = true;
      _statusMessage = 'Accessing GPS hardware...';
      _statusIcon = Icons.radar_outlined;
      _statusColor = Colors.amber[700]!;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setError('Please enable your GPS location services.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _setError('Location permission denied.');
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        _setError('Location permission permanently blocked in settings.');
        return;
      }

      setState(() => _statusMessage = 'Locking GPS coordinates...');
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
      );

      setState(() => _statusMessage = 'Submitting to server...');
      await Future.delayed(const Duration(milliseconds: 800));

      final result = await ApiService.markAttendance(
        studentId: widget.studentId,
        batchId: widget.batchId,
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (result['success']) {
        setState(() {
          _isScanning = false;
          _alreadyMarked = true;
          _statusMessage = 'Attendance verified and recorded!\n${result['message']}';
          _statusIcon = Icons.verified_user_rounded;
          _statusColor = const Color(0xFF10B981);
        });
      } else {
        setState(() {
          _isScanning = false;
          _statusMessage = result['message'];
          _statusIcon = Icons.gpp_bad_outlined;
          _statusColor = Colors.redAccent;
        });
      }
    } catch (e) {
      _setError('Error: $e');
    }
  }

  void _setError(String msg) {
    setState(() {
      _isScanning = false;
      _statusMessage = msg;
      _statusIcon = Icons.error_outline_rounded;
      _statusColor = Colors.redAccent;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(widget.batchName,
            style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_isScanning)
                      const SizedBox(
                        width: 160, height: 160,
                        child: CircularProgressIndicator(
                          strokeWidth: 4,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                        ),
                      ),
                    Container(
                      width: 130, height: 130,
                      decoration: BoxDecoration(
                        color: _statusColor.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                        border: Border.all(color: _statusColor.withValues(alpha: 0.3), width: 2),
                      ),
                      child: Icon(_statusIcon, size: 55, color: _statusColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              const Text('Geofenced Proximity Validation',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 12),

              Text(_statusMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: Colors.black54, height: 1.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 50),

              ElevatedButton.icon(
                onPressed: (_isScanning || _alreadyMarked) ? null : _verifyAndMark,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  disabledBackgroundColor: Colors.grey[200],
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 1,
                ),
                icon: _isScanning
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.fingerprint, color: Colors.white),
                label: Text(
                  _alreadyMarked ? 'ATTENDANCE MARKED ✓' : (_isScanning ? 'VERIFYING...' : 'MARK ATTENDANCE'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
