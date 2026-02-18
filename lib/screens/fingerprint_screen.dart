import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:weather/screens/home_screen.dart';

class FingerprintScreen extends StatefulWidget {
  const FingerprintScreen({super.key});

  @override
  State<FingerprintScreen> createState() => _FingerprintScreenState();
}

class _FingerprintScreenState extends State<FingerprintScreen>
    with SingleTickerProviderStateMixin {
  // ── local_auth instance ──
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _isAuthenticating = false;
  String _statusMessage = 'Tap the fingerprint icon to authenticate';
  bool _canCheckBiometrics = false;
  List<BiometricType> _availableBiometrics = [];

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Pulse animation for the fingerprint icon
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Check biometrics availability on load
    _checkBiometricSupport();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // Step 1: Check if the device supports biometrics
  // ─────────────────────────────────────────────
  Future<void> _checkBiometricSupport() async {
    try {
      // canCheckBiometrics returns true if the device has biometric hardware
      _canCheckBiometrics = await _localAuth.canCheckBiometrics;

      // isDeviceSupported checks if the device supports either biometrics
      // or device credentials (PIN/pattern/password)
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (!_canCheckBiometrics && !isDeviceSupported) {
        setState(() {
          _statusMessage = 'Biometrics not available on this device';
        });
        return;
      }

      // Step 2: Get the list of enrolled biometric types
      // (fingerprint, face, iris, etc.)
      _availableBiometrics = await _localAuth.getAvailableBiometrics();

      if (_availableBiometrics.isEmpty) {
        setState(() {
          _statusMessage =
              'No biometrics enrolled. Please add fingerprint in device settings.';
        });
      } else {
        setState(() {
          _statusMessage = 'Biometrics ready! Tap the icon to authenticate.';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error checking biometrics: $e';
      });
    }
  }

  // ─────────────────────────────────────────────
  // Step 3: Authenticate the user
  // ─────────────────────────────────────────────
  Future<void> _authenticate() async {
    if (_isAuthenticating) return;

    setState(() {
      _isAuthenticating = true;
      _statusMessage = 'Authenticating...';
    });

    try {
      // authenticate() shows the system biometric prompt
      // - localizedReason: message shown to the user
      // - biometricOnly: if true, only biometrics (no PIN fallback)
      // - stickyAuth: if true, auth isn't cancelled on app going to background
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan your fingerprint to login to the Weather App',
        biometricOnly: true,                  // Only fingerprint/face, no PIN fallback
        persistAcrossBackgrounding: true,     // Keep auth dialog open if app goes to background
      );

      if (didAuthenticate) {
        // ── Authentication succeeded ──
        setState(() {
          _statusMessage = '✅ Authentication successful!';
        });

        // Check if user is already signed in to Firebase
        final currentUser = FirebaseAuth.instance.currentUser;  
        
        if (currentUser != null && mounted) {
          // User is already signed in — go directly to HomeScreen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        } else if (mounted) {
          // User is NOT signed in — biometrics passed but no Firebase session
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Fingerprint verified! But no active session found. '
                'Please login first with email/password, then biometric '
                'login will work for subsequent sessions.',
              ),
              backgroundColor: Colors.orangeAccent,
              duration: Duration(seconds: 4),
            ),
          );
          Navigator.pop(context); // Go back to login page
        }
      } else {
        // ── Authentication failed or was cancelled ──
        setState(() {
          _statusMessage = '❌ Authentication failed. Try again.';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Error: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  // ─────────────────────────────────────────────
  // UI
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Back button ──
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new,
                      color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              const Spacer(),

              // ── Title ──
              const Text(
                'Fingerprint Login',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Use your biometrics to access the app',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),

              const SizedBox(height: 50),

              // ── Fingerprint icon with pulse animation ──
              GestureDetector(
                onTap: _authenticate,
                child: ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.15),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.4),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.1),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.fingerprint,
                      size: 70,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // ── Status message ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // ── Loading indicator ──
              if (_isAuthenticating)
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),

              const SizedBox(height: 20),

              // ── Available biometrics info ──
              if (_availableBiometrics.isNotEmpty)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.info_outline,
                          color: Colors.white70, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Available: ${_availableBiometrics.map((b) => b.name).join(', ')}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const Spacer(),

              // ── Retry button ──
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: TextButton.icon(
                  onPressed: _authenticate,
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                  label: const Text(
                    'Try Again',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
