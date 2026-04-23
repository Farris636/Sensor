import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'dart:math' as math;
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _isAuthenticating = false;
  bool _authFailed = false;
  String _statusMessage = 'Memverifikasi identitas Anda...';

  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _fadeController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Pulse animation for fingerprint icon
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Rotate animation for outer ring
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // Fade animation for status text
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    _fadeController.forward();

    // Start authentication after brief delay
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _authenticate();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    setState(() {
      _isAuthenticating = true;
      _authFailed = false;
      _statusMessage = 'Tempelkan jari Anda pada sensor...';
    });

    try {
      // Check if biometrics are available
      final bool canAuthenticateWithBiometrics =
          await _localAuth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();

      if (!canAuthenticate) {
        // Device doesn't support biometrics - navigate anyway for demo
        if (mounted) {
          setState(() {
            _statusMessage =
                'Perangkat tidak mendukung biometrik.\nMelanjutkan...';
          });
          await Future.delayed(const Duration(seconds: 2));
          _navigateToHome();
        }
        return;
      }

      final bool authenticated = await _localAuth.authenticate(
        localizedReason: 'Gunakan fingerprint untuk masuk ke Smart Sensor App',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );

      if (!mounted) return;

      if (authenticated) {
        setState(() {
          _statusMessage = 'Autentikasi Berhasil ✓';
          _isAuthenticating = false;
        });
        await Future.delayed(const Duration(milliseconds: 800));
        _navigateToHome();
      } else {
        _handleAuthFailure();
      }
    } catch (e) {
      if (!mounted) return;
      // If biometric auth throws (e.g., on emulator), show demo mode
      if (e.toString().contains('NotAvailable') ||
          e.toString().contains('not_available') ||
          e.toString().contains('PasscodeNotSet')) {
        setState(() {
          _statusMessage =
              'Mode Demo: Biometrik tidak tersedia.\nMelanjutkan...';
          _isAuthenticating = false;
        });
        await Future.delayed(const Duration(seconds: 2));
        _navigateToHome();
      } else {
        _handleAuthFailure();
      }
    }
  }

  void _handleAuthFailure() {
    setState(() {
      _authFailed = true;
      _isAuthenticating = false;
      _statusMessage = 'Autentikasi Gagal';
    });
    _pulseController.stop();
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0F),
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.3),
                radius: 1.2,
                colors: [Color(0xFF0A1628), Color(0xFF0D0D0F)],
              ),
            ),
          ),

          // Animated background circles
          _buildBackgroundOrbs(),

          // Main content
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // App title
                  _buildAppTitle(),

                  const Spacer(flex: 1),

                  // Fingerprint animation widget
                  _buildFingerprintWidget(),

                  const SizedBox(height: 48),

                  // Status message
                  _buildStatusMessage(),

                  const Spacer(flex: 2),

                  // Retry button (shown on failure)
                  if (_authFailed) _buildRetryButton(),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundOrbs() {
    return AnimatedBuilder(
      animation: _rotateController,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -100,
              right: -80,
              child: Transform.rotate(
                angle: _rotateController.value * 2 * math.pi,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF0A84FF).withOpacity(0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -120,
              left: -60,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF30D158).withOpacity(0.06),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAppTitle() {
    return Column(
      children: [
        const Text(
          'SMART SENSOR',
          style: TextStyle(
            color: Color(0xFF0A84FF),
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 4.0,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'App',
          style: TextStyle(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.5,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF0A84FF).withOpacity(0.3)),
            color: const Color(0xFF0A84FF).withOpacity(0.08),
          ),
          child: const Text(
            'Fingerprint · Accelerometer · Camera',
            style: TextStyle(
              color: Color(0xFF8E8E93),
              fontSize: 11,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFingerprintWidget() {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseAnimation, _rotateController]),
      builder: (context, child) {
        return SizedBox(
          width: 200,
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer rotating dashed ring
              Transform.rotate(
                angle: _rotateController.value * 2 * math.pi,
                child: CustomPaint(
                  size: const Size(190, 190),
                  painter: DashedCirclePainter(
                    color: _authFailed
                        ? const Color(0xFFFF453A).withOpacity(0.4)
                        : const Color(0xFF0A84FF).withOpacity(0.3),
                  ),
                ),
              ),

              // Middle pulse ring
              Transform.scale(
                scale: _authFailed ? 1.0 : _pulseAnimation.value,
                child: Container(
                  width: 155,
                  height: 155,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _authFailed
                          ? const Color(0xFFFF453A).withOpacity(0.2)
                          : const Color(0xFF0A84FF).withOpacity(0.2),
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              // Inner circle with glow
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: _authFailed
                        ? [const Color(0xFF3A1A1A), const Color(0xFF1C0A0A)]
                        : [const Color(0xFF0A1F3D), const Color(0xFF050E1F)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _authFailed
                          ? const Color(0xFFFF453A).withOpacity(0.3)
                          : const Color(0xFF0A84FF).withOpacity(0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                  border: Border.all(
                    color: _authFailed
                        ? const Color(0xFFFF453A).withOpacity(0.5)
                        : const Color(0xFF0A84FF).withOpacity(0.5),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  _authFailed
                      ? Icons.fingerprint
                      : _isAuthenticating
                          ? Icons.fingerprint
                          : Icons.fingerprint,
                  size: 56,
                  color: _authFailed
                      ? const Color(0xFFFF453A)
                      : const Color(0xFF0A84FF),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusMessage() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Column(
        key: ValueKey(_statusMessage),
        children: [
          Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _authFailed
                  ? const Color(0xFFFF453A)
                  : const Color(0xFFAEAEB2),
              fontSize: 16,
              fontWeight: _authFailed ? FontWeight.w600 : FontWeight.w400,
              height: 1.5,
            ),
          ),
          if (_isAuthenticating) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  const Color(0xFF0A84FF).withOpacity(0.8),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRetryButton() {
    return GestureDetector(
      onTap: _authenticate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A84FF), Color(0xFF0066CC)],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A84FF).withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'Coba Lagi',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Custom painter for dashed circle
class DashedCirclePainter extends CustomPainter {
  final Color color;

  DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const dashCount = 24;
    const dashLength = 0.15;
    const gapLength = 0.11;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = (i *
          (dashLength + gapLength) *
          2 *
          math.pi /
          ((dashLength + gapLength) * dashCount));
      final sweepAngle = dashLength * 2 * math.pi / dashCount;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
