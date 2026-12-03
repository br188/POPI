import 'costanti_contatti.dart';

/// Stato del documento `contatti/{idCoppia}` (contatti.md §5.1).
enum StatoContatto {
  inAttesa,
  accettata,
  chiusa;

  /// Valore salvato in Firestore (uguale al nome).
  String get codice => name;

  /// Stato dal valore di Firestore, oppure `null` se sconosciuto.
  static StatoContatto? daCodice(Object? codice) {
    for (final s in values) {
      if (s.name == codice) return s;
    }
    return null;
  }
}

/// Il documento `contatti/{idCoppia}`: un solo documento per coppia, con
/// l'ultima richiesta e il suo stato (contatti.md §5.1).
///
/// Come gli altri modelli, le date sono `DateTime?` (il repository converte
/// i `Timestamp`); subito dopo una scrittura possono valere `null` finché il
/// server non assegna l'ora.
class DocumentoContatto {
  const DocumentoContatto({
    required this.id,
    required this.membri,
    required this.mittente,
    required this.destinatario,
    required this.saluto,
    required this.stato,
    required this.creataIl,
    required this.aggiornataIl,
    required this.chiusaDa,
    required this.chiusaIl,
  });

  // Nomi dei campi in Firestore (le regole usano gli stessi).
  static const String campoMembri = 'membri';
  static const String campoMittente = 'mittente';
  static const String campoDestinatario = 'destinatario';
  static const String campoSaluto = 'saluto';
  static const String campoStato = 'stato';
  static const String campoCreataIl = 'creataIl';
  static const String campoAggiornataIl = 'aggiornataIl';
  static const String campoChiusaDa = 'chiusaDa';
  static const String campoChiusaIl = 'chiusaIl';

  /// Tutti e soli i campi ammessi (nessun motivo, nessun "letto").
  static const List<String> campi = [
    campoMembri,
    campoMittente,
    campoDestinatario,
    campoSaluto,
    campoStato,
    campoCreataIl,
    campoAggiornataIl,
    campoChiusaDa,
    campoChiusaIl,
  ];

  /// Id del documento (`idCoppia`).
  final String id;

  /// I due uid ordinati.
  final List<String> membri;
  final String mittente;
  final String destinatario;

  /// 0–200 caratteri; vuoto quando lo stato è `chiusa`.
  final String saluto;
  final StatoContatto stato;
  final DateTime? creataIl;
  final DateTime? aggiornataIl;

  /// Chi ha chiuso (ritiro, rifiuto, rimozione o blocco), se `chiusa`.
  final String? chiusaDa;
  final DateTime? chiusaIl;

  /// L'altro membro visto da [me].
  String altro(String me) => mittente == me ? destinatario : mittente;

  /// Crea il documento da una mappa con le date già convertite in `DateTime`.
  /// Restituisce `null` se i campi essenziali mancano o sono di tipo
  /// sbagliato (documento rotto: meglio non mostrarlo che mostrarlo male).
  static DocumentoContatto? fromMap(String id, Map<String, dynamic> mappa) {
    final membri = mappa[campoMembri];
    final mittente = mappa[campoMittente];
    final destinatario = mappa[campoDestinatario];
    final stato = StatoContatto.daCodice(mappa[campoStato]);
    if (membri is! List ||
        membri.length != 2 ||
        mittente is! String ||
        destinatario is! String ||
        stato == null) {
      return null;
    }
    DateTime? data(String campo) {
      final v = mappa[campo];
      return v is DateTime ? v : null;
    }

    final saluto = mappa[campoSaluto];
    final chiusaDa = mappa[campoChiusaDa];
    return DocumentoContatto(
      id: id,
      membri: [for (final m in membri) '$m'],
      mittente: mittente,
      destinatario: destinatario,
      saluto: saluto is String ? saluto : '',
      stato: stato,
      creataIl: data(campoCreataIl),
      aggiornataIl: data(campoAggiornataIl),
      chiusaDa: chiusaDa is String ? chiusaDa : null,
      chiusaIl: data(campoChiusaIl),
    );
  }

  /// Mappa con le date come `DateTime` (per i test e i finti; per scrivere
  /// su Firestore il repository usa l'ora del server).
  Map<String, Object?> toMap() => {
    campoMembri: List<String>.of(membri),
    campoMittente: mittente,
    campoDestinatario: destinatario,
    campoSaluto: saluto,
    campoStato: stato.codice,
    campoCreataIl: creataIl,
    campoAggiornataIl: aggiornataIl,
    campoChiusaDa: chiusaDa,
    campoChiusaIl: chiusaIl,
  };

  @override
  bool operator ==(Object other) =>
      other is DocumentoContatto &&
      other.id == id &&
      other.membri.length == membri.length &&
      other.membri.indexed.every((e) => membri[e.$1] == e.$2) &&
      other.mittente == mittente &&
      other.destinatario == destinatario &&
      other.saluto == saluto &&
      other.stato == stato &&
      other.creataIl == creataIl &&
      other.aggiornataIl == aggiornataIl &&
      other.chiusaDa == chiusaDa &&
      other.chiusaIl == chiusaIl;

  @override
  int get hashCode => Object.hash(
    id,
    Object.hashAll(membri),
    mittente,
    destinatario,
    saluto,
    stato,
    creataIl,
    aggiornataIl,
    chiusaDa,
    chiusaIl,
  );

  /// Niente uid né saluto nel testo: i log restano puliti (§9).
  @override
  String toString() => 'DocumentoContatto(${stato.name})';
}

/// Esito di [puoRiaprire]: se si può già inviare una nuova richiesta e, se
/// no, da quando (`dal`, ora esatta in cui scade l'attesa).
typedef Riapertura = ({bool puo, DateTime? dal});

/// Si può riaprire (T5) una relazione chiusa? (contatti.md §4.3, CC9)
///
/// - Chi ha chiuso (`chiusaDa == me`) dopo 24 ore da `chiusaIl`;
/// - l'altro dopo 30 giorni.
///
/// Esattamente allo scadere si può (24 h → sì, 23 h 59 → no).
/// Se il documento non è `chiusa` la risposta è `(puo: false, dal: null)`:
/// lo stato è un altro (inviata, ricevuta, contatto). Se `chiusaIl` non è
/// ancora arrivata dal server (chiusura appena fatta) si conta da [ora].
/// Le regole restano l'autorità: questa funzione serve solo a mostrare lo
/// stato "In attesa di riaprire" con la data.
Riapertura puoRiaprire(DocumentoContatto documento, String me, DateTime ora) {
  if (documento.stato != StatoContatto.chiusa) return (puo: false, dal: null);
  final attesa = documento.chiusaDa == me
      ? CostantiContatti.attesaRiaperturaChiHaChiuso
      : CostantiContatti.attesaRiaperturaAltro;
  final dal = (documento.chiusaIl ?? ora).add(attesa);
  final puo = !ora.isBefore(dal);
  return (puo: puo, dal: puo ? null : dal);
}

/// Stato della relazione con un papà visto da me (contatti.md §2).
enum StatoRelazione {
  /// Nessun documento, oppure chiusa e riapribile: "Chiedi il contatto".
  nessuno,

  /// Ho inviato una richiesta in attesa: "Richiesta inviata" + "Ritira".
  inviata,

  /// Ho ricevuto una richiesta in attesa: saluto + "Accetta" / "Rifiuta".
  ricevuta,

  /// Siamo contatti: "Scrivi a Luca" + menu "Rimuovi contatto".
  contatto,

  /// Chiusa e non ancora riapribile: pulsante non attivo con la data.
  inAttesaDiRiaprire,

  /// C'è un blocco in una delle due direzioni: "Questo profilo non è più
  /// disponibile." (stesso stato per entrambe le direzioni, così
  /// l'interfaccia non può rivelare a chi è stato bloccato di esserlo:
  /// sicurezza.md §3.5).
  nonDisponibile,
}

/// La relazione con un papà, pronta per l'area azioni della scheda.
class RelazioneContatto {
  const RelazioneContatto({
    required this.stato,
    this.documento,
    this.riapribileDal,
  });

  static const RelazioneContatto nessuna = RelazioneContatto(
    stato: StatoRelazione.nessuno,
  );

  static const RelazioneContatto nonDisponibile = RelazioneContatto(
    stato: StatoRelazione.nonDisponibile,
  );

  final StatoRelazione stato;

  /// Il documento della coppia, se esiste (per il saluto ricevuto e le date).
  /// `null` quando lo stato è [StatoRelazione.nonDisponibile].
  final DocumentoContatto? documento;

  /// Solo per [StatoRelazione.inAttesaDiRiaprire]: ora da cui si potrà
  /// inviare una nuova richiesta ("dal 2 gennaio", data locale).
  final DateTime? riapribileDal;

  /// Il saluto da mostrare nello stato [StatoRelazione.ricevuta] (vuoto se
  /// l'altro non ha scritto nulla).
  String get saluto => documento?.saluto ?? '';

  @override
  bool operator ==(Object other) =>
      other is RelazioneContatto &&
      other.stato == stato &&
      other.documento == documento &&
      other.riapribileDal == riapribileDal;

  @override
  int get hashCode => Object.hash(stato, documento, riapribileDal);

  @override
  String toString() => 'RelazioneContatto(${stato.name})';
}

/// Calcola la relazione vista da [me] (contatti.md §2): il blocco
/// ([escluso], in una delle due direzioni) prevale su tutto.
RelazioneContatto calcolaRelazione({
  required DocumentoContatto? documento,
  required String me,
  required DateTime ora,
  bool escluso = false,
}) {
  if (escluso) return RelazioneContatto.nonDisponibile;
  if (documento == null) return RelazioneContatto.nessuna;
  switch (documento.stato) {
    case StatoContatto.inAttesa:
      return RelazioneContatto(
        stato: documento.mittente == me
            ? StatoRelazione.inviata
            : StatoRelazione.ricevuta,
        documento: documento,
      );
    case StatoContatto.accettata:
      return RelazioneContatto(
        stato: StatoRelazione.contatto,
        documento: documento,
      );
    case StatoContatto.chiusa:
      final r = puoRiaprire(documento, me, ora);
      return RelazioneContatto(
        stato: r.puo
            ? StatoRelazione.nessuno
            : StatoRelazione.inAttesaDiRiaprire,
        documento: documento,
        riapribileDal: r.dal,
      );
  }
}

/// Mezzanotte UTC del giorno di [ora] (come `request.time.date()` nelle
/// regole).
DateTime mezzanotteUtc(DateTime ora) {
  final u = ora.toUtc();
  return DateTime.utc(u.year, u.month, u.day);
}

/// Nuovo valore del contatore giornaliero dopo una richiesta (T1/T5,
/// contatti.md §5.2), oppure `null` se il limite di 20 è già raggiunto.
///
/// - Se [giorno] è oggi (UTC): [nelGiorno] + 1;
/// - altrimenti (ieri, assente): giorno = oggi e numero = 1.
({DateTime giorno, int numero})? contatoreDopoRichiesta({
  required DateTime? giorno,
  required int? nelGiorno,
  required DateTime ora,
}) {
  final oggi = mezzanotteUtc(ora);
  final precedente =
      giorno != null && mezzanotteUtc(giorno) == oggi ? (nelGiorno ?? 0) : 0;
  if (precedente >= CostantiContatti.richiesteMassimeAlGiorno) return null;
  return (giorno: oggi, numero: precedente + 1);
}
