import 'dart:developer' as developer;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'opzioni_firebase_demo.dart';

/// Porte degli emulatori (devono coincidere con `firebase.json`).
const int portaEmulatoreAuth = 9099;
const int portaEmulatoreFirestore = 8080;
const int portaEmulatoreStorage = 9199;

/// Inizializza Firebase e, se [usaEmulatori] è `true`, collega Auth,
/// Firestore e Storage alla Firebase Emulator Suite su [hostEmulatori].
///
/// Va chiamata una sola volta in `main()`, prima di `runApp`.
/// Nota: dall'emulatore Android il computer si raggiunge con `10.0.2.2`,
/// non con `127.0.0.1` (si cambia con `--dart-define=HOST_EMULATORI=10.0.2.2`).
Future<void> inizializzaFirebase({
  required bool usaEmulatori,
  required String hostEmulatori,
}) async {
  await Firebase.initializeApp(options: OpzioniFirebaseDemo.piattaformaCorrente);

  if (usaEmulatori) {
    // L'ordine conta: gli emulatori vanno impostati prima di ogni altra chiamata.
    FirebaseFirestore.instance.useFirestoreEmulator(
      hostEmulatori,
      portaEmulatoreFirestore,
    );
    await FirebaseStorage.instance.useStorageEmulator(
      hostEmulatori,
      portaEmulatoreStorage,
    );
    await FirebaseAuth.instance.useAuthEmulator(
      hostEmulatori,
      portaEmulatoreAuth,
    );
    developer.log(
      'Collegato agli emulatori su $hostEmulatori '
      '(Auth $portaEmulatoreAuth, Firestore $portaEmulatoreFirestore, '
      'Storage $portaEmulatoreStorage)',
      name: 'popi.firebase',
    );
  }
}
