// Punto d'ingresso dei test contro gli emulatori. Un solo file di test, così
// regole e Auth girano in sequenza sullo stesso emulatore (la pulizia tra un
// test e l'altro non deve interferire con altri file eseguiti in parallelo).
//
//   firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"

import 'package:flutter_test/flutter_test.dart';

import 'attacchi_p5.dart';
import 'attacchi_s1.dart';
import 'auth_emulatore.dart';
import 'emulatore.dart';
import 'regole_chat.dart';
import 'regole_contatti.dart';
import 'regole_eventi.dart';
import 'regole_firestore.dart';
import 'regole_profilo.dart';
import 'regole_sicurezza.dart';
import 'regole_sicurezza_p5.dart';
import 'regole_zona.dart';

void main() {
  setUpAll(preparaSalto);
  group('Regole Firestore R1-R16', definisciRegoleFirestore);
  group('Regole profilo RP/RS', definisciRegoleProfilo);
  group('Regole papà vicini RV1-RV15', definisciRegoleVicini);
  group('Regole zona di casa RR1-RR14', definisciRegoleZona);
  group('Regole contatti RC1-RC22', definisciRegoleContatti);
  group('Regole blocchi e segnalazioni RB/RG', definisciRegoleSicurezza);
  group('Regole chat RM1-RM17', definisciRegoleChat);
  group('Regole eventi RE1-RE26', definisciRegoleEventi);
  group('Sicurezza P5 SEC-013/014/015', definisciRegoleSicurezzaP5);
  group('Attacchi simulati S1 AT1-AT17', definisciAttacchiS1);
  group('Attacchi simulati P5 AT1 e AT18-AT29', definisciAttacchiP5);
  group('Auth sull\'emulatore', definisciProveAuth);
}
