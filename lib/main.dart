import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app/popi_app.dart';
import 'services/inizializzazione_firebase.dart';

/// `true` (predefinito) per collegarsi alla Firebase Emulator Suite.
/// Per disattivarlo: `flutter run --dart-define=USA_EMULATORI=false`
/// (serve però un progetto Firebase reale, passo P0.14).
const bool usaEmulatori = bool.fromEnvironment(
  'USA_EMULATORI',
  defaultValue: true,
);

/// Indirizzo degli emulatori. Dall'emulatore Android usare
/// `--dart-define=HOST_EMULATORI=10.0.2.2`.
const String hostEmulatori = String.fromEnvironment(
  'HOST_EMULATORI',
  defaultValue: '127.0.0.1',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await inizializzaFirebase(
    usaEmulatori: usaEmulatori,
    hostEmulatori: hostEmulatori,
  );
  runApp(const ProviderScope(child: PopiApp()));
}
