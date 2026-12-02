import 'dart:async';

import '../models/documento_utente.dart';
import '../models/errore_accesso.dart';
import '../models/stato_accesso.dart';
import '../models/utente_auth.dart';

/// Tempo massimo per conoscere lo stato di accesso all'avvio (spec §3.1).
const Duration attesaMassimaStatoAccesso = Duration(seconds: 10);

/// Combina il flusso dell'utente autenticato con quello del suo documento
/// `utenti/{uid}` e produce il flusso degli stati S0–S4.
///
/// Come funziona, passo per passo:
/// 1. all'inizio emette S0 (caricamento);
/// 2. a ogni nuovo utente:
///    - se è `null` o non ha verificato l'email emette subito S1 o S2;
///    - se ha verificato l'email si mette in ascolto del suo documento e
///      emette S3 o S4 a ogni cambiamento del documento;
/// 3. se per [attesaMassima] non arriva nessuno stato nuovo mentre lo si
///    aspetta, emette S0 con errore "nessuna rete" (la schermata Avvio
///    mostrerà "Riprova"), ma continua ad ascoltare: se lo stato arriva dopo,
///    lo emette normalmente;
/// 4. gli errori dei flussi diventano S0 con l'errore corrispondente.
Stream<StatoAccesso> flussoStatoAccesso({
  required Stream<UtenteAuth?> utenti,
  required Stream<DocumentoUtente?> Function(String uid) documento,
  Duration attesaMassima = attesaMassimaStatoAccesso,
}) {
  late final StreamController<StatoAccesso> controllore;
  StreamSubscription<UtenteAuth?>? ascoltoUtenti;
  StreamSubscription<DocumentoUtente?>? ascoltoDocumento;
  Timer? timer;

  void emetti(StatoAccesso stato) {
    timer?.cancel();
    if (!controllore.isClosed) controllore.add(stato);
  }

  void emettiErrore(Object errore) {
    final codice =
        errore is EccezioneAccesso ? errore.errore : ErroreAccesso.sconosciuto;
    emetti(StatoAccesso.caricamento(errore: codice));
  }

  // Avvia (o riavvia) il conto alla rovescia mentre si aspetta uno stato.
  void avviaAttesa() {
    timer?.cancel();
    timer = Timer(attesaMassima, () {
      if (!controllore.isClosed) {
        controllore.add(
          const StatoAccesso.caricamento(errore: ErroreAccesso.nessunaRete),
        );
      }
    });
  }

  void suNuovoUtente(UtenteAuth? utente) {
    // Il documento dell'utente precedente non interessa più.
    ascoltoDocumento?.cancel();
    ascoltoDocumento = null;

    if (utente == null || !utente.emailVerificata) {
      emetti(calcolaStatoAccesso(utente, null));
      return;
    }
    // Email verificata: serve il documento per scegliere tra S3 e S4.
    // Nel frattempo resta lo stato precedente (niente salti verso Avvio).
    avviaAttesa();
    ascoltoDocumento = documento(utente.uid).listen(
      (doc) => emetti(calcolaStatoAccesso(utente, doc)),
      onError: emettiErrore,
    );
  }

  controllore = StreamController<StatoAccesso>(
    onListen: () {
      controllore.add(const StatoAccesso.caricamento());
      avviaAttesa();
      ascoltoUtenti = utenti.listen(suNuovoUtente, onError: emettiErrore);
    },
    onCancel: () async {
      timer?.cancel();
      await ascoltoDocumento?.cancel();
      await ascoltoUtenti?.cancel();
    },
  );
  // distinct(): il router non viene avvisato se lo stato non cambia.
  return controllore.stream.distinct();
}
