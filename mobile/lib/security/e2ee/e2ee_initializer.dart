import 'e2ee_engine.dart';
import 'signal_identity.dart';
import 'signal_key_provisioner.dart';
import '../../storage/local_database.dart';

class E2eeInitializer {
  E2eeInitializer({
    E2eeEngine? engine,
  }) : _engine = engine ?? E2eeEngine.instance;

  final E2eeEngine _engine;

  Future<void> initialize({
    required LocalDatabase database,
    required SignalIdentity identity,
  }) async {
    await _engine.initialize();

    final provisioner = SignalKeyProvisioner(
      database: database,
      identity: identity,
    );

    await provisioner.provision();
  }
}
