// Bozza del modulo "Crea evento" in 5 passi e validatori (eventi.md §3.3,
// §3.6, §5.1, CE4).
//
// Funzioni pure: restituiscono `null` se il valore va bene, altrimenti un
// [ErroreCampoEvento]. Le regole Firestore fanno gli stessi controlli
// (stesse lunghezze, stessa espressione per email, link e 6 cifre): se ne
// cambi uno, cambialo anche in `firestore.rules`. Lunghezze in caratteri
// Unicode, come `size()` nelle regole.

import '../core/geo/geohash.dart';
import '../core/validazione/testo_sicuro.dart' show contieneTagHtml;
import '../core/validazione/validatori_profilo.dart'
    show contieneContenutoVietato, lunghezza, pulisciNome, pulisciPresentazione;
import 'costanti_eventi.dart';
import 'costanti_profilo.dart';
import 'evento.dart';

/// I passi del modulo (barra "Passo 2 di 5").
enum PassoEvento { cosa, quando, dove, partecipanti, riepilogo }

/// Campi del modulo (chiave degli errori in linea).
enum CampoEvento {
  titolo,
  descrizione,
  tipo,
  fasce,
  inizio,
  durata,
  luogo,
  luogoNome,
  indirizzo,
  luogoPubblico,
  maxPartecipanti,
  notaCosto,
  motivoAnnullamento,
}

/// Errori dei campi (testi del designer; tra parentesi l'idea).
enum ErroreCampoEvento {
  /// Meno del minimo ("Almeno 5 caratteri").
  troppoCorto,

  /// Oltre il massimo.
  troppoLungo,

  /// Email, link o 6+ cifre: "Niente email, link o numeri di telefono: i
  /// contatti passano dalla chat dell'app."
  contenutoVietato,

  /// Scelta obbligatoria mancante (tipo, data, durata, luogo sulla mappa).
  mancante,

  /// Fascia non ammessa o ripetuta (non dovrebbe accadere dall'interfaccia).
  nonValido,

  /// "Scegli un orario tra un'ora e 90 giorni da adesso."
  orarioFuoriIntervallo,

  /// Durata fuori da 30 minuti–12 ore o non multipla di 30 minuti.
  durataNonValida,

  /// Casella "luogo pubblico" non spuntata.
  nonConfermato,

  /// Massimo fuori da 2–30.
  fuoriIntervallo,

  /// "Ci sono già 6 partecipanti: il minimo è 6." (solo in modifica).
  sottoPartecipanti,
}

// ---------------------------------------------------------------------------
// Validatori dei singoli campi (testo GIÀ ripulito)
// ---------------------------------------------------------------------------

ErroreCampoEvento? _testo(
  String testo,
  int minimo,
  int massimo, {
  bool controllaVietato = true,
}) {
  final n = lunghezza(testo);
  if (n < minimo) return ErroreCampoEvento.troppoCorto;
  if (n > massimo) return ErroreCampoEvento.troppoLungo;
  // Un tag HTML (`<script>`...) conta come contenuto vietato, come nella
  // presentazione del profilo (BUG-010); vale anche per il motivo.
  if (contieneTagHtml(testo) ||
      (controllaVietato && contieneContenutoVietato(testo))) {
    return ErroreCampoEvento.contenutoVietato;
  }
  return null;
}

ErroreCampoEvento? validaTitoloEvento(String t) =>
    _testo(t, CostantiEventi.titoloMinimo, CostantiEventi.titoloMassimo);

ErroreCampoEvento? validaDescrizioneEvento(String t) => _testo(
  t,
  CostantiEventi.descrizioneMinimo,
  CostantiEventi.descrizioneMassimo,
);

ErroreCampoEvento? validaLuogoNome(String t) =>
    _testo(t, CostantiEventi.luogoNomeMinimo, CostantiEventi.luogoNomeMassimo);

ErroreCampoEvento? validaIndirizzo(String t) =>
    _testo(t, 0, CostantiEventi.indirizzoMassimo);

ErroreCampoEvento? validaNotaCosto(String t) =>
    _testo(t, 0, CostantiEventi.notaCostoMassimo);

/// Motivo dell'annullamento: lunghezza (0–200) e niente HTML. Testo già
/// ripulito con `pulisciPresentazione`.
ErroreCampoEvento? validaMotivoAnnullamento(String t) => _testo(
  t,
  0,
  CostantiEventi.motivoAnnullamentoMassimo,
  controllaVietato: false,
);

/// Fasce: 0–6 codici ammessi, senza ripetizioni.
ErroreCampoEvento? validaFasceEvento(List<String> fasce) {
  if (fasce.length > CostantiProfilo.fasceFigli.length ||
      fasce.toSet().length != fasce.length ||
      !fasce.every(CostantiProfilo.fasceFigli.contains)) {
    return ErroreCampoEvento.nonValido;
  }
  return null;
}

/// Inizio tra adesso + 1 ora e adesso + 90 giorni (inclusi).
ErroreCampoEvento? validaInizioEvento(DateTime? inizio, DateTime adesso) {
  if (inizio == null) return ErroreCampoEvento.mancante;
  if (inizio.isBefore(adesso.add(CostantiEventi.anticipoMinimo)) ||
      inizio.isAfter(adesso.add(CostantiEventi.anticipoMassimo))) {
    return ErroreCampoEvento.orarioFuoriIntervallo;
  }
  return null;
}

/// Durata da 30 minuti a 12 ore, a passi di 30 minuti.
ErroreCampoEvento? validaDurataEvento(Duration? durata) {
  if (durata == null) return ErroreCampoEvento.mancante;
  if (durata < CostantiEventi.durataMinima ||
      durata > CostantiEventi.durataMassima ||
      durata.inMinutes % CostantiEventi.passoDurata.inMinutes != 0) {
    return ErroreCampoEvento.durataNonValida;
  }
  return null;
}

/// Massimo 2–30 e, in modifica, non sotto i partecipanti attuali.
ErroreCampoEvento? validaMaxPartecipanti(int massimo, {int attuali = 1}) {
  if (massimo < CostantiEventi.partecipantiMinimo ||
      massimo > CostantiEventi.partecipantiMassimo) {
    return ErroreCampoEvento.fuoriIntervallo;
  }
  if (massimo < attuali) return ErroreCampoEvento.sottoPartecipanti;
  return null;
}

// ---------------------------------------------------------------------------
// Bozza
// ---------------------------------------------------------------------------

/// La bozza del modulo (in memoria finché il flusso è aperto, §3.3).
/// I testi sono quelli digitati: si ripuliscono in validazione e in
/// [dati].
class BozzaEvento {
  const BozzaEvento({
    this.titolo = '',
    this.descrizione = '',
    this.conBambini,
    this.fasceBambini = const [],
    this.inizio,
    this.durata,
    this.luogo,
    this.luogoNome = '',
    this.indirizzo = '',
    this.comune = '',
    this.luogoPubblicoConfermato = false,
    this.maxPartecipanti = CostantiEventi.partecipantiPredefinito,
    this.gratuito = true,
    this.notaCosto = '',
    this.partecipantiAttuali = 1,
  });

  /// Bozza precompilata per la modifica (§3.6): la casella del luogo
  /// pubblico è già confermata (lo era alla creazione).
  factory BozzaEvento.daEvento(Evento e) => BozzaEvento(
    titolo: e.titolo,
    descrizione: e.descrizione,
    conBambini: e.conBambini,
    fasceBambini: e.fasceBambini,
    inizio: e.inizio,
    durata: e.fine.difference(e.inizio),
    luogo: e.luogo,
    luogoNome: e.luogoNome,
    indirizzo: e.indirizzo,
    comune: e.comune,
    luogoPubblicoConfermato: true,
    maxPartecipanti: e.maxPartecipanti,
    gratuito: e.gratuito,
    notaCosto: e.notaCosto,
    partecipantiAttuali: e.numeroPartecipanti,
  );

  final String titolo;
  final String descrizione;

  /// `null` finché non si sceglie "Con bambini" o "Solo papà".
  final bool? conBambini;
  final List<String> fasceBambini;

  /// Data e ora di inizio (ora locale).
  final DateTime? inizio;
  final Duration? durata;

  /// Segnaposto sulla mappa (già arrotondato).
  final Punto? luogo;
  final String luogoNome;
  final String indirizzo;

  /// Comune del luogo (dalla geocodifica inversa o dal comune più vicino).
  final String comune;
  final bool luogoPubblicoConfermato;
  final int maxPartecipanti;
  final bool gratuito;
  final String notaCosto;

  /// Partecipanti attuali (1 in creazione): il massimo non scende sotto.
  final int partecipantiAttuali;

  /// Fine calcolata (`null` senza inizio o durata).
  DateTime? get fine {
    final i = inizio, d = durata;
    return i == null || d == null ? null : i.add(d);
  }

  /// La bozza contiene qualcosa: uscendo si chiede conferma (§3.3).
  bool get haDati =>
      titolo.trim().isNotEmpty ||
      descrizione.trim().isNotEmpty ||
      conBambini != null ||
      inizio != null ||
      luogo != null ||
      luogoNome.trim().isNotEmpty;

  /// Errori in linea dei campi di [passo] (mappa vuota = "Avanti" attivo).
  /// [adesso] serve all'orario.
  Map<CampoEvento, ErroreCampoEvento> errori(
    PassoEvento passo,
    DateTime adesso,
  ) {
    final e = <CampoEvento, ErroreCampoEvento>{};
    void metti(CampoEvento c, ErroreCampoEvento? errore) {
      if (errore != null) e[c] = errore;
    }

    switch (passo) {
      case PassoEvento.cosa:
        metti(CampoEvento.titolo, validaTitoloEvento(pulisciNome(titolo)));
        metti(
          CampoEvento.descrizione,
          validaDescrizioneEvento(pulisciPresentazione(descrizione)),
        );
        if (conBambini == null) e[CampoEvento.tipo] = ErroreCampoEvento.mancante;
        if (conBambini == true) {
          metti(CampoEvento.fasce, validaFasceEvento(fasceBambini));
        }
      case PassoEvento.quando:
        metti(CampoEvento.inizio, validaInizioEvento(inizio, adesso));
        metti(CampoEvento.durata, validaDurataEvento(durata));
      case PassoEvento.dove:
        if (luogo == null || comune.trim().isEmpty) {
          e[CampoEvento.luogo] = ErroreCampoEvento.mancante;
        }
        metti(CampoEvento.luogoNome, validaLuogoNome(pulisciNome(luogoNome)));
        metti(CampoEvento.indirizzo, validaIndirizzo(pulisciNome(indirizzo)));
        if (!luogoPubblicoConfermato) {
          e[CampoEvento.luogoPubblico] = ErroreCampoEvento.nonConfermato;
        }
      case PassoEvento.partecipanti:
        metti(
          CampoEvento.maxPartecipanti,
          validaMaxPartecipanti(
            maxPartecipanti,
            attuali: partecipantiAttuali,
          ),
        );
        if (!gratuito) {
          metti(CampoEvento.notaCosto, validaNotaCosto(pulisciNome(notaCosto)));
        }
      case PassoEvento.riepilogo:
        for (final p in [
          PassoEvento.cosa,
          PassoEvento.quando,
          PassoEvento.dove,
          PassoEvento.partecipanti,
        ]) {
          e.addAll(errori(p, adesso));
        }
    }
    return e;
  }

  /// "Avanti" attivo?
  bool passoValido(PassoEvento passo, DateTime adesso) =>
      errori(passo, adesso).isEmpty;

  /// I dati da scrivere, ripuliti; `null` se la bozza non è valida.
  DatiEvento? dati(DateTime adesso) {
    if (!passoValido(PassoEvento.riepilogo, adesso)) return null;
    final i = inizio!;
    return DatiEvento(
      titolo: pulisciNome(titolo),
      descrizione: pulisciPresentazione(descrizione),
      conBambini: conBambini!,
      fasceBambini: conBambini! ? List.unmodifiable(fasceBambini) : const [],
      inizio: i,
      fine: i.add(durata!),
      luogoNome: pulisciNome(luogoNome),
      indirizzo: pulisciNome(indirizzo),
      comune: pulisciNome(comune),
      luogo: arrotondaLuogo(luogo!),
      maxPartecipanti: maxPartecipanti,
      gratuito: gratuito,
      notaCosto: gratuito ? '' : pulisciNome(notaCosto),
    );
  }

  BozzaEvento copia({
    String? titolo,
    String? descrizione,
    bool? conBambini,
    List<String>? fasceBambini,
    DateTime? inizio,
    Duration? durata,
    Punto? luogo,
    String? luogoNome,
    String? indirizzo,
    String? comune,
    bool? luogoPubblicoConfermato,
    int? maxPartecipanti,
    bool? gratuito,
    String? notaCosto,
  }) => BozzaEvento(
    titolo: titolo ?? this.titolo,
    descrizione: descrizione ?? this.descrizione,
    conBambini: conBambini ?? this.conBambini,
    fasceBambini: fasceBambini ?? this.fasceBambini,
    inizio: inizio ?? this.inizio,
    durata: durata ?? this.durata,
    luogo: luogo ?? this.luogo,
    luogoNome: luogoNome ?? this.luogoNome,
    indirizzo: indirizzo ?? this.indirizzo,
    comune: comune ?? this.comune,
    luogoPubblicoConfermato:
        luogoPubblicoConfermato ?? this.luogoPubblicoConfermato,
    maxPartecipanti: maxPartecipanti ?? this.maxPartecipanti,
    gratuito: gratuito ?? this.gratuito,
    notaCosto: notaCosto ?? this.notaCosto,
    partecipantiAttuali: partecipantiAttuali,
  );

  @override
  String toString() => 'BozzaEvento()';
}
