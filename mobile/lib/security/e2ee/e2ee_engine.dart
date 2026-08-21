import 'package:libsignal/libsignal.dart';

class E2eeEngine {
  E2eeEngine._();

  static final E2eeEngine instance = E2eeEngine._();

  Future<void>? _initialization;

  Future<void> initialize() {
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    await LibSignal.init();
  }

  bool get isInitialized => LibSignal.isInitialized;

  void requireInitialized() {
    if (!LibSignal.isInitialized) {
      throw StateError(
        'E2EE engine has not been initialized.',
      );
    }
  }
}
