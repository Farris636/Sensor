import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'camera_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  // Shake detection parameters
  static const double _shakeThreshold = 15.0;
  static const int _shakeCooldownMs = 1000;
  DateTime _lastShakeTime = DateTime.now();

  // Previous accelerometer values
  double _lastX = 0, _lastY = 0, _lastZ = 0;
  bool _firstReading = true;

  // Animation controllers
  late AnimationController _waveController;
  late AnimationController _cardEnterController;
  late AnimationController _shakeIndicatorController;
  late Animation<double> _cardEnterAnimation;
  late Animation<double> _shakeIndicatorAnimation;

  bool _isShaking = false;
  int _shakeCount = 0;

  @override
  void initState() {
    super.initState();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _cardEnterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _cardEnterAnimation = CurvedAnimation(
      parent: _cardEnterController,
      curve: Curves.easeOutBack,
    );

    _shakeIndicatorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _shakeIndicatorAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _shakeIndicatorController,
        curve: Curves.elasticOut,
      ),
    );

    // Start card entrance animation
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _cardEnterController.forward();
    });

    // Start accelerometer listener
    _startShakeDetection();
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _waveController.dispose();
    _cardEnterController.dispose();
    _shakeIndicatorController.dispose();
    super.dispose();
  }

  void _startShakeDetection() {
    _accelerometerSubscription =
        accelerometerEventStream(
          samplingPeriod: SensorInterval.normalInterval,
        ).listen(
          (AccelerometerEvent event) {
            if (_firstReading) {
              _lastX = event.x;
              _lastY = event.y;
              _lastZ = event.z;
              _firstReading = false;
              return;
            }

            // Calculate delta
            final double deltaX = (event.x - _lastX).abs();
            final double deltaY = (event.y - _lastY).abs();
            final double deltaZ = (event.z - _lastZ).abs();

            // Update last values
            _lastX = event.x;
            _lastY = event.y;
            _lastZ = event.z;

            // Check if shake threshold exceeded
            if (deltaX > _shakeThreshold ||
                deltaY > _shakeThreshold ||
                deltaZ > _shakeThreshold) {
              final now = DateTime.now();
              if (now.difference(_lastShakeTime).inMilliseconds >
                  _shakeCooldownMs) {
                _lastShakeTime = now;
                _onShakeDetected();
              }
            }
          },
          onError: (error) {
            debugPrint('Accelerometer error: $error');
          },
        );
  }

  void _onShakeDetected() {
    if (!mounted) return;

    setState(() {
      _isShaking = true;
      _shakeCount++;
    });

    // Animate shake indicator
    _shakeIndicatorController.forward(from: 0.0);

    // Show SnackBar
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('📳', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Device digoyang!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    'Gerakan shake terdeteksi',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1C1C1E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: const Color(0xFFFF9F0A).withOpacity(0.5),
            width: 1,
          ),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
        padding: const EdgeInsets.all(14),
      ),
    );

    // Reset shake state
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _isShaking = false);
    });
  }

  void _openCamera() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const CameraScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                .animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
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
          _buildBackground(),

          // Content
          SafeArea(
            child: Column(
              children: [
                // AppBar
                _buildAppBar(),

                // Body content
                Expanded(
                  child: AnimatedBuilder(
                    animation: _cardEnterAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, 40 * (1 - _cardEnterAnimation.value)),
                        child: Opacity(
                          opacity: _cardEnterAnimation.value.clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),

                          // Welcome card
                          _buildWelcomeCard(),

                          const SizedBox(height: 20),

                          // Sensor status cards
                          _buildSensorStatusRow(),

                          const SizedBox(height: 20),

                          // Camera button
                          _buildCameraButton(),

                          const SizedBox(height: 20),

                          // Shake info card
                          _buildShakeInfoCard(),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0D0D0F), Color(0xFF0D0D0F)],
                ),
              ),
            ),
            Positioned(
              top: -80,
              left: -40,
              child: Transform.scale(
                scale:
                    0.95 + 0.05 * math.sin(_waveController.value * 2 * math.pi),
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF0A84FF).withOpacity(0.07),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 100,
              right: -60,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFFF9F0A).withOpacity(0.05),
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

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0A84FF), Color(0xFF0066CC)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.sensors_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Smart Sensor App',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Semua sensor aktif',
                style: TextStyle(
                  color: Color(0xFF30D158),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF30D158).withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF30D158).withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF30D158),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Color(0xFF30D158),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0A84FF).withOpacity(0.15),
            const Color(0xFF0A84FF).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF0A84FF).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat Datang! 👋',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Autentikasi berhasil. Semua sensor\ntelah siap digunakan.',
                  style: TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF30D158), Color(0xFF25A244)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF30D158).withOpacity(0.3),
                  blurRadius: 15,
                ),
              ],
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorStatusRow() {
    return Row(
      children: [
        Expanded(
          child: _buildSensorCard(
            icon: Icons.fingerprint,
            label: 'Fingerprint',
            status: 'Terverifikasi',
            color: const Color(0xFF30D158),
            iconBg: const Color(0xFF0A3320),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AnimatedBuilder(
            animation: _shakeIndicatorAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _isShaking
                    ? 1.0 + 0.05 * _shakeIndicatorAnimation.value
                    : 1.0,
                child: _buildSensorCard(
                  icon: Icons.vibration_rounded,
                  label: 'Accelerometer',
                  status: _isShaking ? 'SHAKE!' : 'Monitoring',
                  color: _isShaking
                      ? const Color(0xFFFF9F0A)
                      : const Color(0xFF0A84FF),
                  iconBg: _isShaking
                      ? const Color(0xFF2A1A00)
                      : const Color(0xFF0A1F3D),
                  isActive: _isShaking,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSensorCard({
    required IconData icon,
    required String label,
    required String status,
    required Color color,
    required Color iconBg,
    bool isActive = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive
              ? color.withOpacity(0.4)
              : Colors.white.withOpacity(0.06),
        ),
        boxShadow: isActive
            ? [BoxShadow(color: color.withOpacity(0.2), blurRadius: 15)]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8E8E93),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            status,
            style: TextStyle(
              color: isActive ? color : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraButton() {
    return GestureDetector(
      onTap: _openCamera,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1C1C1E), Color(0xFF2C2C2E)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF375F), Color(0xFFCC2A47)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF375F).withOpacity(0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buka Kamera',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Preview langsung & ambil foto',
                    style: TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
                  ),
                ],
              ),
            ),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Color(0xFF8E8E93),
                size: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShakeInfoCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF0A84FF),
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'Panduan Sensor',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9F0A).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$_shakeCount× shake',
                  style: const TextStyle(
                    color: Color(0xFFFF9F0A),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildInfoRow(
            '📳',
            'Shake Detection',
            'Goyangkan perangkat untuk memicu notifikasi',
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            '📸',
            'Kamera',
            'Tekan tombol "Buka Kamera" untuk preview langsung',
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            '🔐',
            'Biometrik',
            'Fingerprint digunakan saat pertama membuka aplikasi',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String emoji, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFD1D1D6),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                desc,
                style: const TextStyle(
                  color: Color(0xFF636366),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
