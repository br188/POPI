import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app/popi_app.dart';
import 'services/inizializzazione_firebase.dart';

/// Richiesta di usare la Firebase Emulator Suite: `true` (predefinito)
/// durante lo sviluppo. Per disattivarla: `flutter run
/// --dart-define=USA_EMULATORI=false` (serve però un progetto Firebase
/// reale, passo P0.14).
///
/// SEC-007: in una build di release gli emulatori non si usano MAI,
/// qualunque sia questo valore (vedi `emulatoriDaUsare`).
const bool richiestaEmulatori = bool.fromEnvironment(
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
    usaEmulatori: richiestaEmulatori,
    hostEmulatori: hostEmulatori,
  );
  runApp(const ProviderScope(child: PopiApp()));
}
