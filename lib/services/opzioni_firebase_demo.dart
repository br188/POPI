import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Opzioni Firebase del progetto DIMOSTRATIVO `demo-popi`.
///
/// Sono valori FITTIZI, non segreti: i progetti con prefisso `demo-`
/// funzionano solo con la Firebase Emulator Suite e non esistono nel cloud.
/// Quando ci si collegherà al progetto reale `popi-dev` (passo P0.14) questo
/// file verrà affiancato da quello generato con `flutterfire configure`,
/// che NON andrà nel repository se contiene chiavi reali.
abstract final class OpzioniFirebaseDemo {
  static const String idProgetto = 'demo-popi';
  static const String _apiKey = 'demo-api-key';
  static const String _mittente = '000000000000';

  /// Opzioni per la piattaforma su cui gira l'app.
  static FirebaseOptions get piattaformaCorrente {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        // Le altre piattaforme non sono target di POPI.
        throw UnsupportedError(
          'Piattaforma non supportata: $defaultTargetPlatform',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:$_mittente:web:0000000000000000000000',
    messagingSenderId: _mittente,
    projectId: idProgetto,
    authDomain: '$idProgetto.firebaseapp.com',
    storageBucket: '$idProgetto.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:$_mittente:android:0000000000000000000000',
    messagingSenderId: _mittente,
    projectId: idProgetto,
    storageBucket: '$idProgetto.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:$_mittente:ios:0000000000000000000000',
    messagingSenderId: _mittente,
    projectId: idProgetto,
    storageBucket: '$idProgetto.appspot.com',
    iosBundleId: 'it.popi.popi',
  );
}
