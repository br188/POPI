// Aiuti dei test di M1 (profilo): app intera con utente verificato, consensi
// correnti e servizi finti per profilo, posizione, geocoder e foto.


import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/core/router/router_app.dart';
import 'package:popi/providers/servizi_provider.dart';

import '../providers/finti_profilo.dart';
import 'aiuti_schermate.dart';

export '../providers/finti_profilo.dart';
export 'aiuti_schermate.dart';

/// Tutto quel che serve per pilotare l'app di M1.
class AmbienteProfilo {
  AmbienteProfilo({
    RepositoryProfiliFinto? profili,
    ServizioPosizioneFinto? posizione,
    ServizioGeocodificaFinto? geocoder,
    SelettoreImmaginiFinto? selettore,
    this.adesso,
  })  : profili = profili ?? RepositoryProfiliFinto(),
        posizione = posizione ?? ServizioPosizioneFinto(),
        geocoder = geocoder ?? ServizioGeocodificaFinto(),
        selettore = selettore ?? SelettoreImmaginiFinto(),
        servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato),
        utenti = RepositoryUtentiFinto() {
    utenti.imposta(utenteVerificato.uid, documentoCorrente());
  }

  final RepositoryProfiliFinto profili;
  final ServizioPosizioneFinto posizione;
  final ServizioGeocodificaFinto geocoder;
  final SelettoreImmaginiFinto selettore;
  final ServizioAccessoFinto servizio;
  final RepositoryUtentiFinto utenti;
  final DateTime Function()? adesso;

  String get uid => utenteVerificato.uid;
}

/// Avvia l'app intera con l'ambiente dato.
Future<void> avviaProfilo(
  WidgetTester tester,
  AmbienteProfilo a, {
  Vista vista = const Vista(),
  bool attendi = true,
  bool ignoraOverflowCrescere = true,
}) async {
  if (ignoraOverflowCrescere) ignoraOverflowSchedaCrescere();
  tester.view.physicalSize = Size(vista.larghezza, vista.altezza);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = vista.testo;
  tester.platformDispatcher.platformBrightnessTestValue =
      vista.scuro ? Brightness.dark : Brightness.light;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        servizioAccessoProvider.overrideWithValue(a.servizio),
        repositoryUtentiProvider.overrideWithValue(a.utenti),
        repositoryProfiliProvider.overrideWithValue(a.profili),
        servizioPosizioneProvider.overrideWithValue(a.posizione),
        servizioGeocodificaProvider.overrideWithValue(a.geocoder),
        selettoreImmaginiProvider.overrideWithValue(a.selettore),
        if (a.adesso != null) orologioProvider.overrideWithValue(a.adesso!),
      ],
      child: const PopiApp(),
    ),
  );
  if (attendi) await tester.pumpAndSettle();
}

/// Naviga come farebbe un link diretto.
void vaiA(WidgetTester tester, String percorso) {
  final c = ProviderScope.containerOf(tester.element(find.byType(PopiApp)));
  c.read(routerProvider).go(percorso);
}

/// Un JPEG valido, per i test della foto.
Uint8List immagineDiProva() =>
    Uint8List.fromList(img.encodeJpg(img.Image(width: 64, height: 64)));

/// Passo 1 -> Avanti con il nome dato.
Future<void> passoNome(WidgetTester t, String nome) async {
  await scrivi(t, 'campo_nome', nome);
  await tocca(t, 'onboarding_avanti');
  await t.pumpAndSettle();
}

/// Passo 2 con la posizione (servizi finti): spiegazione, lettura, conferma.
Future<void> passoZonaConPosizione(WidgetTester t) async {
  await tocca(t, 'zona_usa_posizione');
  await t.pumpAndSettle();
  await tocca(t, 'zona_conferma');
  await t.pumpAndSettle();
}

/// Passo 2 con la città a mano "Milano (MI)".
Future<void> passoZonaAMano(WidgetTester t) async {
  await tocca(t, 'zona_a_mano');
  await t.pumpAndSettle();
  await sceltaCitta(t);
}

Future<void> sceltaCitta(WidgetTester t,
    {String testo = 'Milano', String risultato = 'citta_Milano_MI'}) async {
  await scrivi(t, 'campo_citta', testo);
  await t.pump(const Duration(seconds: 2));
  await t.pumpAndSettle();
  await tocca(t, risultato);
  await tocca(t, 'citta_conferma');
  await t.pumpAndSettle();
}

Future<void> passoInteressi(WidgetTester t) async {
  await tocca(t, 'interesse_calcio');
  await tocca(t, 'onboarding_avanti');
  await t.pumpAndSettle();
}

/// BUG-002: la scheda "Come crescere" va in overflow anche a 360 dp con testo
/// 100% (Row senza Expanded). Finché non è risolto, i flussi che passano da
/// Il mio profilo ignorano SOLO quell'overflow, per poter verificare il resto.
/// I test di layout (layout_profilo_test.dart) NON lo ignorano.
void ignoraOverflowSchedaCrescere() {
  final precedente = FlutterError.onError;
  addTearDown(() => FlutterError.onError = precedente);
  FlutterError.onError = (d) {
    final testo = d.toString();
    if (testo.contains('overflowed') &&
        testo.contains('scheda_come_crescere.dart')) {
      return;
    }
    precedente?.call(d);
  };
}

/// Sceglie la foto dalla galleria. L'elaborazione gira in un isolate vero
/// (`compute`): serve `runAsync` per lasciarla finire.
Future<void> scegliFotoDaGalleria(WidgetTester t) async {
  await tocca(t, 'foto_scegli');
  await t.pumpAndSettle();
  await t.tap(chiave('foto_galleria'));
  await t.pump();
  await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
  await t.pumpAndSettle();
}
