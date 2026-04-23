import 'package:sensors_plus/sensors_plus.dart';

class ShakeService {
  Function()? onShake;

  void startListening() {
    accelerometerEvents.listen((event) {
      double acceleration =
          event.x * event.x + event.y * event.y + event.z * event.z;

      if (acceleration > 30) {
        if (onShake != null) onShake!();
      }
    });
  }
}
