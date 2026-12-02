// Finti (fake) in memoria dei repository di contatti e sicurezza (M3).
//
// Uso (anche per designer e tester):
//   final contatti = RepositoryContattiFinto();
//   final sicurezza = RepositorySicurezzaFinto(contatti: contatti);
//   ProviderScope(overrides: [
//     repositoryContattiProvider.overrideWithValue(contatti),
//     repositorySicurezzaProvider.overrideWithValue(sicurezza),
//   ])
//
// Si comportano come le regole e le transazioni vere per i casi più comuni
// (transizioni T1–T5, attese di riapertura, limite di 20 al giorno, blocco
// che chiude il contatto) e permettono di programmare:
// - `prossimoErrore`: la prossima azione fallisce con quel codice;
// - `reteAssente`: ogni azione fallisce con `nessunaRete` (niente coda);
// - `ritardo` / `attesa`: le azioni aspettano prima di rispondere;
// - `scritture`: registro delle scritture riuscite (per contare i doppi tocchi).

import 'dart:async';

import 'package:popi/models/blocco.dart';
import 'package:popi/models/coppia.dart';
import 'package:popi/models/costanti_contatti.dart';
import 'package:popi/models/errore_contatti.dart';
import 'package:popi/models/errore_sicurezza.dart';
import 'package:popi/models/messaggio.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/segnalazione.dart';
import 'package:popi/services/repository_contatti.dart';
import 'package:popi/services/repository_sicurezza.dart';

/// Documento di coppia comodo nei test.
DocumentoContatto documentoContatto({
  required String mittente,
  required String destinatario,
  StatoContatto stato = StatoContatto.inAttesa,
  String saluto = '',
  DateTime? creataIl,
  String? chiusaDa,
  DateTime? chiusaIl,
}) {
  final id = idCoppia(mittente, destinatario);
  final membri = membriDiCoppia(id)!;
  final data = creataIl ?? DateTime.utc(2026, 12, 1, 10);
  return DocumentoContatto(
    id: id,
    membri: [membri.$1, membri.$2],
    mittente: mittente,
    destinatario: destinatario,
    saluto: stato == StatoContatto.chiusa ? '' : saluto,
    stato: stato,
    creataIl: data,
    aggiornataIl: chiusaIl ?? data,
    chiusaDa: stato == StatoContatto.chiusa ? (chiusaDa ?? mittente) : null,
    chiusaIl: stato == StatoContatto.chiusa ? (chiusaIl ?? data) : null,
  );
}

/// Base comune: notifiche dei cambiamenti agli ascoltatori.
mixin _Osservabile {
  final StreamController<void> _cambi = StreamController<void>.broadcast();

  /// Se impostato, ogni nuovo ascolto termina subito con questo errore.
  Object? erroreAscolto;

  void notifica() => _cambi.add(null);

  /// Flusso che emette subito il valore attuale e poi a ogni [notifica].
  Stream<T> osserva<T>(T Function() calcola) {
    StreamSubscription<void>? cambi;
    late final StreamController<T> uscita;
    uscita = StreamController<T>(
      onListen: () {
        final errore = erroreAscolto;
        if (errore != null) {
          uscita.addError(errore);
          return;
        }
        uscita.add(calcola());
        cambi = _cambi.stream.listen((_) => uscita.add(calcola()));
      },
      onCancel: () => cambi?.cancel(),
    );
    return uscita.stream;
  }
}

class RepositoryContattiFinto with _Osservabile implements RepositoryContatti {
  RepositoryContattiFinto({DateTime Function()? orologio})
    : ora = orologio ?? (() => DateTime.utc(2026, 12, 2, 10));

  /// Orologio usato per attese e contatore (modificabile nei test).
  DateTime Function() ora;

  /// Documenti per idCoppia.
  final Map<String, DocumentoContatto> documenti = {};

  /// Registro delle scritture riuscite, es. `chiedi aaa->bbb`.
  final List<String> scritture = [];

  /// Chat 1:1 preparate all'accettazione (idCoppia).
  final Set<String> chatPreparate = {};

  /// Uid con il profilo non disponibile (nascosto, sospeso, eliminato):
  /// `chiedi` verso di loro fallisce con `nonDisponibile`.
  final Set<String> nonDisponibili = {};

  /// Coppie bloccate (impostate da [RepositorySicurezzaFinto]): nessuna
  /// richiesta né accettazione.
  final Set<String> coppieBloccate = {};

  /// Richieste fatte oggi per uid (limite di 20).
  final Map<String, int> richiesteOggi = {};

  ErroreContatti? prossimoErrore;
  bool reteAssente = false;
  Duration? ritardo;
  Completer<void>? attesa;

  /// Aggiunge (o sostituisce) un documento e avvisa gli ascoltatori.
  void aggiungi(DocumentoContatto documento) {
    documenti[documento.id] = documento;
    notifica();
  }

  /// Dati di partenza di contatti.md §11.1 con uid uguali ai nomi brevi:
  /// A↔C accettata, C→B in attesa con saluto, B↔H chiusa da H 2 giorni fa.
  void aggiungiDatiDiProva({
    String a = 'A',
    String b = 'B',
    String c = 'C',
    String h = 'H',
  }) {
    aggiungi(
      documentoContatto(
        mittente: a,
        destinatario: c,
        stato: StatoContatto.accettata,
      ),
    );
    aggiungi(
      documentoContatto(
        mittente: c,
        destinatario: b,
        saluto: 'Ciao Luca, anche io ho due bimbi piccoli.',
      ),
    );
    aggiungi(
      documentoContatto(
        mittente: b,
        destinatario: h,
        stato: StatoContatto.chiusa,
        chiusaDa: h,
        chiusaIl: ora().subtract(const Duration(days: 2)),
      ),
    );
  }

  Future<void> _preparaAzione() async {
    final r = ritardo;
    if (r != null) await Future<void>.delayed(r);
    final a = attesa;
    if (a != null) await a.future;
    if (reteAssente) throw const EccezioneContatti(ErroreContatti.nessunaRete);
    final e = prossimoErrore;
    if (e != null) {
      prossimoErrore = null;
      throw EccezioneContatti(e);
    }
  }

  List<DocumentoContatto> _filtra(bool Function(DocumentoContatto) test) {
    final lista = documenti.values.where(test).toList();
    lista.sort((x, y) => (y.creataIl ?? ora()).compareTo(x.creataIl ?? ora()));
    return lista;
  }

  @override
  Stream<DocumentoContatto?> ascoltaRelazione(String me, String altro) =>
      osserva(() => documenti[idCoppia(me, altro)]);

  @override
  Stream<List<DocumentoContatto>> ascoltaRicevute(String me) => osserva(
    () => _filtra(
      (d) => d.destinatario == me && d.stato == StatoContatto.inAttesa,
    ),
  );

  @override
  Stream<List<DocumentoContatto>> ascoltaInviate(String me) => osserva(
    () => _filtra((d) => d.mittente == me && d.stato == StatoContatto.inAttesa),
  );

  @override
  Stream<List<DocumentoContatto>> ascoltaContatti(String me) => osserva(
    () => _filtra(
      (d) => d.membri.contains(me) && d.stato == StatoContatto.accettata,
    ),
  );

  @override
  Future<void> chiedi(String me, String altro, String saluto) async {
    await _preparaAzione();
    final id = idCoppia(me, altro);
    if (nonDisponibili.contains(altro) || coppieBloccate.contains(id)) {
      throw const EccezioneContatti(ErroreContatti.nonDisponibile);
    }
    final attuale = documenti[id];
    if (attuale != null) {
      switch (attuale.stato) {
        case StatoContatto.inAttesa:
          if (attuale.mittente == me) return;
          throw const EccezioneContatti(ErroreContatti.richiestaIncrociata);
        case StatoContatto.accettata:
          throw const EccezioneContatti(ErroreContatti.nonPiuValida);
        case StatoContatto.chiusa:
          if (!puoRiaprire(attuale, me, ora()).puo) {
            throw const EccezioneContatti(ErroreContatti.attesaInCorso);
          }
      }
    }
    final fatte = richiesteOggi[me] ?? 0;
    if (fatte >= CostantiContatti.richiesteMassimeAlGiorno) {
      throw const EccezioneContatti(ErroreContatti.limiteGiornaliero);
    }
    richiesteOggi[me] = fatte + 1;
    scritture.add('chiedi $me->$altro');
    aggiungi(
      documentoContatto(
        mittente: me,
        destinatario: altro,
        saluto: saluto,
        creataIl: ora(),
      ),
    );
  }

  DocumentoContatto _richiedi(
    String me,
    String altro,
    bool Function(DocumentoContatto) ammesso,
  ) {
    final d = documenti[idCoppia(me, altro)];
    if (d == null || !ammesso(d)) {
      throw const EccezioneContatti(ErroreContatti.nonPiuValida);
    }
    return d;
  }

  @override
  Future<void> accetta(String me, String altro) async {
    await _preparaAzione();
    final d = _richiedi(
      me,
      altro,
      (d) => d.stato == StatoContatto.inAttesa && d.destinatario == me,
    );
    if (coppieBloccate.contains(d.id)) {
      throw const EccezioneContatti(ErroreContatti.nonPiuValida);
    }
    scritture.add('accetta $me->$altro');
    chatPreparate.add(d.id);
    aggiungi(
      documentoContatto(
        mittente: d.mittente,
        destinatario: d.destinatario,
        stato: StatoContatto.accettata,
        saluto: d.saluto,
        creataIl: d.creataIl,
      ),
    );
  }

  Future<void> _chiudi(
    String nome,
    String me,
    String altro,
    bool Function(DocumentoContatto) ammesso,
  ) async {
    await _preparaAzione();
    final d = _richiedi(me, altro, ammesso);
    scritture.add('$nome $me->$altro');
    chiudiDocumento(d, me);
  }

  /// Chiude il documento [d] da parte di [me] (usato anche dal blocco).
  void chiudiDocumento(DocumentoContatto d, String me) {
    aggiungi(
      documentoContatto(
        mittente: d.mittente,
        destinatario: d.destinatario,
        stato: StatoContatto.chiusa,
        creataIl: d.creataIl,
        chiusaDa: me,
        chiusaIl: ora(),
      ),
    );
  }

  @override
  Future<void> rifiuta(String me, String altro) => _chiudi(
    'rifiuta',
    me,
    altro,
    (d) => d.stato == StatoContatto.inAttesa && d.destinatario == me,
  );

  @override
  Future<void> ritira(String me, String altro) => _chiudi(
    'ritira',
    me,
    altro,
    (d) => d.stato == StatoContatto.inAttesa && d.mittente == me,
  );

  @override
  Future<void> rimuovi(String me, String altro) =>
      _chiudi('rimuovi', me, altro, (d) => d.stato == StatoContatto.accettata);
}

class RepositorySicurezzaFinto
    with _Osservabile
    implements RepositorySicurezza {
  /// Con [contatti] il blocco chiude anche il contatto aperto (come il
  /// batch vero) e impedisce nuove richieste.
  RepositorySicurezzaFinto({this.contatti});

  final RepositoryContattiFinto? contatti;

  /// Tutti i blocchi (di tutti gli utenti).
  final List<Blocco> blocchi = [];

  /// Segnalazioni ricevute (il client vero non le può rileggere).
  final List<Segnalazione> segnalazioni = [];

  /// Registro delle scritture riuscite, es. `blocca aaa->bbb`.
  final List<String> scritture = [];

  ErroreSicurezza? prossimoErrore;
  bool reteAssente = false;
  Duration? ritardo;
  Completer<void>? attesa;

  /// Data dei blocchi creati dal finto.
  DateTime Function() ora = () => DateTime.utc(2026, 12, 2, 10);

  /// Aggiunge un blocco già esistente (dati di partenza).
  void aggiungiBlocco(
    String bloccante,
    String bloccato, {
    String nome = 'Papà',
  }) {
    blocchi.add(
      Blocco(
        bloccante: bloccante,
        bloccato: bloccato,
        nomeBloccato: nome,
        creatoIl: ora(),
      ),
    );
    contatti?.coppieBloccate.add(idCoppia(bloccante, bloccato));
    notifica();
  }

  Future<void> _preparaAzione() async {
    final r = ritardo;
    if (r != null) await Future<void>.delayed(r);
    final a = attesa;
    if (a != null) await a.future;
    if (reteAssente) {
      throw const EccezioneSicurezza(ErroreSicurezza.nessunaRete);
    }
    final e = prossimoErrore;
    if (e != null) {
      prossimoErrore = null;
      throw EccezioneSicurezza(e);
    }
  }

  @override
  Future<void> blocca(String me, String altro, String nome) async {
    await _preparaAzione();
    if (blocchi.any((b) => b.bloccante == me && b.bloccato == altro)) return;
    final c = contatti;
    if (c != null) {
      final d = c.documenti[idCoppia(me, altro)];
      if (d != null && d.stato != StatoContatto.chiusa) {
        c.chiudiDocumento(d, me);
      }
    }
    scritture.add('blocca $me->$altro');
    aggiungiBlocco(me, altro, nome: nome);
  }

  @override
  Future<void> sblocca(String me, String altro) async {
    await _preparaAzione();
    final prima = blocchi.length;
    blocchi.removeWhere((b) => b.bloccante == me && b.bloccato == altro);
    if (blocchi.length == prima) return;
    final id = idCoppia(me, altro);
    final ancora = blocchi.any((b) => idCoppia(b.bloccante, b.bloccato) == id);
    if (!ancora) contatti?.coppieBloccate.remove(id);
    scritture.add('sblocca $me->$altro');
    notifica();
  }

  @override
  Stream<List<Blocco>> ascoltaBloccatiDaMe(String me) => osserva(
    () => [
      for (final b in blocchi)
        if (b.bloccante == me) b,
    ],
  );

  @override
  Stream<List<Blocco>> ascoltaChiMiHaBloccato(String me) => osserva(
    () => [
      for (final b in blocchi)
        if (b.bloccato == me) b,
    ],
  );

  @override
  Future<void> segnalaUtente(
    String me,
    String altro,
    MotivoSegnalazione motivo,
    String nota,
  ) async {
    await _preparaAzione();
    segnalazioni.add(
      Segnalazione.utente(
        autore: me,
        segnalato: altro,
        motivo: motivo,
        nota: nota,
      ),
    );
    scritture.add('segnalaUtente $me->$altro');
  }

  @override
  Future<void> segnalaMessaggio(
    String me,
    String chatId,
    Messaggio messaggio,
    MotivoSegnalazione motivo,
    String nota,
  ) async {
    if (motivo == MotivoSegnalazione.profiloFalso) {
      throw ArgumentError.value(motivo, 'motivo');
    }
    await _preparaAzione();
    segnalazioni.add(
      Segnalazione.messaggio(
        autore: me,
        segnalato: messaggio.autore,
        motivo: motivo,
        nota: nota,
        chatId: chatId,
        messaggioId: messaggio.id,
        testoMessaggio: messaggio.testo,
      ),
    );
    scritture.add('segnalaMessaggio $me->${messaggio.autore}');
  }
}
