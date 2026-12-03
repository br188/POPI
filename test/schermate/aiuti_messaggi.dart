// Aiuti dei widget test di M3-M4 (contatti, sicurezza, chat): app intera con
// l'utente di prova, profilo completo e i finti di test/providers/.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/models/coppia.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/providers/servizi_provider.dart';

import '../providers/finti_m3_m4.dart';
import '../providers/finti_vicini.dart';
import 'aiuti_profilo.dart';

export '../providers/finti_m3_m4.dart';
export 'aiuti_profilo.dart';

/// Istante fisso condiviso con i finti (2 dicembre 2026, 10:00 UTC).
DateTime oraDiProva() => DateTime.utc(2026, 12, 2, 10);

/// Ambiente di M3-M4: utente di prova con profilo visibile, qualche papà e
/// i finti di contatti, sicurezza e chat.
class AmbienteMessaggi {
  AmbienteMessaggi({bool nascosto = false}) {
    base = AmbienteProfilo(adesso: oraDiProva);
    base.profili.imposta(
      base.uid,
      profiloVicino(nome: 'Io', visibile: !nascosto),
    );
    base.vicini.profili[base.uid] = profiloVicino(
      nome: 'Io',
      visibile: !nascosto,
    );
    for (final (uid, nome) in altri) {
      base.vicini.profili[uid] = profiloVicino(
        nome: nome,
        presentazione: 'Ciao, sono $nome.',
      );
    }
  }

  late final AmbienteProfilo base;
  final FintiM3M4 finti = FintiM3M4();

  /// Papà di prova (uid, nome).
  static const List<(String, String)> altri = [
    ('uid-luca', 'Luca'),
    ('uid-marco', 'Marco'),
    ('uid-paolo', 'Paolo'),
  ];

  String get io => base.uid;

  /// Chat 1:1 con [altro] (id deterministico) e contatto accettato.
  String contattoConChat(
    String altro, {
    int messaggi = 0,
    int nonLetti = 0,
    String? ultimoDi,
  }) {
    finti.contatti.aggiungi(
      documentoContatto(
        mittente: io,
        destinatario: altro,
        stato: StatoContatto.accettata,
      ),
    );
    finti.chat.aggiungiDiretta(
      io,
      altro,
      messaggiDiProva: messaggi,
      ultimoDi: ultimoDi ?? altro,
      nonLettiPer: {io: nonLetti},
    );
    return idCoppia(io, altro);
  }
}

/// Avvia l'app intera con l'ambiente di M3-M4.
Future<void> avviaMessaggi(
  WidgetTester tester,
  AmbienteMessaggi a, {
  Vista vista = const Vista(),
  String? percorso,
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
  final b = a.base;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        servizioAccessoProvider.overrideWithValue(b.servizio),
        repositoryUtentiProvider.overrideWithValue(b.utenti),
        repositoryProfiliProvider.overrideWithValue(b.profili),
        repositoryViciniProvider.overrideWithValue(b.vicini),
        servizioPosizioneProvider.overrideWithValue(b.posizione),
        servizioGeocodificaProvider.overrideWithValue(b.geocoder),
        selettoreImmaginiProvider.overrideWithValue(b.selettore),
        orologioProvider.overrideWithValue(oraDiProva),
        ...a.finti.override,
      ],
      child: const PopiApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (percorso != null) {
    vaiA(tester, percorso);
    await tester.pumpAndSettle();
  }
}
