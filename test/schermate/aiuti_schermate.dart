// Aiuti comuni ai widget test delle schermate di accesso (P0.15).

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/providers/servizi_provider.dart';

import '../providers/finti_accesso.dart';
import '../providers/finti_profilo.dart';
import '../providers/finti_m3_m4.dart';
import '../providers/finti_vicini.dart';

export '../providers/finti_accesso.dart';

const UtenteAuth utenteVerificato = UtenteAuth(
  uid: 'uid-a@b.it',
  email: 'a@b.it',
  emailVerificata: true,
);
const UtenteAuth utenteNonVerificato = UtenteAuth(
  uid: 'uid-a@b.it',
  email: 'a@b.it',
  emailVerificata: false,
);

/// Opzioni di visualizzazione di una prova.
class Vista {
  const Vista({
    this.larghezza = 360,
    this.altezza = 640,
    this.testo = 1.0,
    this.scuro = false,
  });
  final double larghezza;
  final double altezza;
  final double testo;
  final bool scuro;
}

/// Avvia l'app intera con servizi finti e attende che si stabilizzi.
Future<void> avviaApp(
  WidgetTester tester,
  ServizioAccessoFinto servizio,
  RepositoryUtentiFinto repository, {
  Vista vista = const Vista(),
  bool attendi = true,
}) async {
  tester.view.physicalSize = Size(vista.larghezza, vista.altezza);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = vista.testo;
  tester.platformDispatcher.platformBrightnessTestValue = vista.scuro
      ? Brightness.dark
      : Brightness.light;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        servizioAccessoProvider.overrideWithValue(servizio),
        repositoryUtentiProvider.overrideWithValue(repository),
        // M1 (adattamento dello sviluppatore, P1.2): profilo completo per
        // tutti, così i flussi di M0 che arrivano a Home restano validi.
        repositoryViciniProvider.overrideWithValue(RepositoryViciniFinto()),
        repositoryProfiliProvider.overrideWithValue(
          RepositoryProfiliFinto(profiloPerChiunque: true),
        ),
        // M3-M4 (adattamento dello sviluppatore, P3.2): finti di contatti,
        // sicurezza e chat (vuoti).
        ...overrideFintiM3M4(),
      ],
      child: const PopiApp(),
    ),
  );
  if (attendi) await tester.pumpAndSettle();
}

Finder chiave(String k) => find.byKey(Key(k));

/// Tocca l'elemento con la chiave, portandolo prima in vista.
Future<void> tocca(WidgetTester tester, String k) async {
  await tester.ensureVisible(chiave(k));
  await tester.pump();
  await tester.tap(chiave(k));
  await tester.pump();
}

Future<void> scrivi(WidgetTester tester, String k, String testo) async {
  await tester.ensureVisible(chiave(k));
  await tester.enterText(chiave(k), testo);
  await tester.pump();
}

/// Compila il modulo di registrazione.
Future<void> compilaRegistrazione(
  WidgetTester tester, {
  String email = 'papa@esempio.it',
  String password = 'Password1',
  String? conferma,
  bool maggiorenne = true,
  bool consensi = true,
}) async {
  await scrivi(tester, 'registrati_email', email);
  await scrivi(tester, 'registrati_password', password);
  await scrivi(tester, 'registrati_conferma', conferma ?? password);
  if (maggiorenne) await tocca(tester, 'registrati_maggiorenne');
  if (consensi) await tocca(tester, 'registrati_consensi');
}

/// Da Benvenuto a Registrati.
Future<void> apriRegistrazione(WidgetTester tester) async {
  await tocca(tester, 'benvenuto_crea_account');
  await tester.pumpAndSettle();
}

Future<void> apriAccesso(WidgetTester tester) async {
  await tocca(tester, 'benvenuto_accedi');
  await tester.pumpAndSettle();
}
