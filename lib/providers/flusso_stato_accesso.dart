import 'dart:async';

import '../models/documento_utente.dart';
import '../models/errore_accesso.dart';
import '../models/errore_profilo.dart';
import '../models/profilo.dart';
import '../models/stato_accesso.dart';
import '../models/utente_auth.dart';

/// Tempo massimo per conoscere lo stato di accesso all'avvio (spec §3.1).
const Duration attesaMassimaStatoAccesso = Duration(seconds: 10);

/// Combina il flusso dell'utente autenticato con quelli del suo documento
/// `utenti/{uid}` e del suo profilo `profili/{uid}` e produce il flusso
/// degli stati S0–S5.
///
/// Come funziona, passo per passo:
/// 1. all'inizio emette S0 (caricamento);
/// 2. a ogni nuovo utente:
///    - se è `null` o non ha verificato l'email emette subito S1 o S2;
///    - se ha verificato l'email si mette in ascolto del suo documento:
///      con consensi assenti o vecchi emette S3;
///    - con consensi correnti si mette in ascolto anche del profilo ed
///      emette S4 (profilo assente o incompleto) o S5 (completo) a ogni
///      cambiamento. Finché il profilo non è arrivato NON emette nulla di
///      nuovo: mai Onboarding "per default" (profilo.md §2);
/// 3. se per [attesaMassima] non arriva nessuno stato nuovo mentre lo si
///    aspetta, emette S0 con errore "nessuna rete" (la schermata Avvio
///    mostrerà "Riprova"), ma continua ad ascoltare: se lo stato arriva dopo,
///    lo emette normalmente;
/// 4. gli errori dei flussi diventano S0 con l'errore corrispondente
///    (`EccezioneProfilo` → "nessuna rete" o "sconosciuto").
Stream<StatoAccesso> flussoStatoAccesso({
  required Stream<UtenteAuth?> utenti,
  required Stream<DocumentoUtente?> Function(String uid) documento,
  required Stream<Profilo?> Function(String uid) profilo,
  Duration attesaMassima = attesaMassimaStatoAccesso,
}) {
  late final StreamController<StatoAccesso> controllore;
  StreamSubscription<UtenteAuth?>? ascoltoUtenti;
  StreamSubscription<DocumentoUtente?>? ascoltoDocumento;
  StreamSubscription<Profilo?>? ascoltoProfilo;
  Timer? timer;

  // Ultimi valori noti per l'utente corrente.
  DocumentoUtente? ultimoDocumento;
  Profilo? ultimoProfilo;
  var profiloNoto = false;

  void emetti(StatoAccesso stato) {
    timer?.cancel();
    if (!controllore.isClosed) controllore.add(stato);
  }

  void emettiErrore(Object errore) {
    final codice = switch (errore) {
      EccezioneAccesso(:final errore) => errore,
      EccezioneProfilo(errore: ErroreProfilo.nessunaRete) =>
        ErroreAccesso.nessunaRete,
      _ => ErroreAccesso.sconosciuto,
    };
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

  void smettiProfilo() {
    ascoltoProfilo?.cancel();
    ascoltoProfilo = null;
    ultimoProfilo = null;
    profiloNoto = false;
  }

  void suNuovoDocumento(UtenteAuth utente, DocumentoUtente? doc) {
    ultimoDocumento = doc;
    if (doc == null || !doc.consensiCorrenti) {
      smettiProfilo();
      emetti(calcolaStatoAccesso(utente, doc));
      return;
    }
    if (profiloNoto) {
      emetti(calcolaStatoAccesso(utente, doc, ultimoProfilo));
      return;
    }
    if (ascoltoProfilo != null) return; // già in attesa del profilo
    // Consensi correnti: serve il profilo per scegliere tra S4 e S5.
    avviaAttesa();
    ascoltoProfilo = profilo(utente.uid).listen(
      (p) {
        ultimoProfilo = p;
        profiloNoto = true;
        emetti(calcolaStatoAccesso(utente, ultimoDocumento, p));
      },
      onError: emettiErrore,
    );
  }

  void suNuovoUtente(UtenteAuth? utente) {
    // Documento e profilo dell'utente precedente non interessano più.
    ascoltoDocumento?.cancel();
    ascoltoDocumento = null;
    ultimoDocumento = null;
    smettiProfilo();

    if (utente == null || !utente.emailVerificata) {
      emetti(calcolaStatoAccesso(utente, null));
      return;
    }
    // Email verificata: serve il documento per scegliere tra S3 e S4/S5.
    // Nel frattempo resta lo stato precedente (niente salti verso Avvio).
    avviaAttesa();
    ascoltoDocumento = documento(utente.uid).listen(
      (doc) => suNuovoDocumento(utente, doc),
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
      await ascoltoProfilo?.cancel();
      await ascoltoDocumento?.cancel();
      await ascoltoUtenti?.cancel();
    },
  );
  // distinct(): il router non viene avvisato se lo stato non cambia.
  return controllore.stream.distinct();
}
