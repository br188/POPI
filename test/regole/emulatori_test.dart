// Punto d'ingresso dei test contro gli emulatori. Un solo file di test, così
// regole e Auth girano in sequenza sullo stesso emulatore (la pulizia tra un
// test e l'altro non deve interferire con altri file eseguiti in parallelo).
//
//   firebase emulators:exec --project demo-popi --only auth,firestore "flutter test test/regole"

import 'package:flutter_test/flutter_test.dart';

import 'auth_emulatore.dart';
import 'emulatore.dart';
import 'regole_firestore.dart';

void main() {
  setUpAll(preparaSalto);
  group('Regole Firestore R1-R16', definisciRegoleFirestore);
  group('Auth sull\'emulatore', definisciProveAuth);
}
