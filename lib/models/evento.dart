import '../core/geo/geohash.dart';
import 'costanti_eventi.dart';

/// Stato di un evento (eventi.md §5.1).
enum StatoEvento {
  /// Pubblicato e valido.
  attivo,

  /// Annullato dall'organizzatore: chat in sola lettura, fuori da "Vicino".
  annullato,

  /// Tolto dalla moderazione (solo da console): non si mostra.
  rimosso;

  String get codice => name;

  static StatoEvento? daCodice(Object? codice) {
    for (final s in values) {
      if (s.name == codice) return s;
    }
    return null;
  }
}

/// Prefisso dell'id della chat di un evento (`chat/evento_{id}`).
const String prefissoChatEvento = 'evento_';

/// Id della chat dell'evento [eventoId] (per `Percorsi.chatDi`).
String idChatEvento(String eventoId) => '$prefissoChatEvento$eventoId';

/// Id dell'evento dalla chat, `null` se [chatId] non è di un evento.
String? idEventoDaChat(String chatId) =>
    chatId.startsWith(prefissoChatEvento) &&
        chatId.length > prefissoChatEvento.length
    ? chatId.substring(prefissoChatEvento.length)
    : null;

/// Un evento `eventi/{id}` (eventi.md §5.1). Immutabile.
///
/// Nessuna foto, nessun dato dei partecipanti, nessuna posizione
/// dell'organizzatore: [luogo] è il luogo PUBBLICO scelto da lui.
class Evento {
  const Evento({
    required this.id,
    required this.organizzatore,
    required this.titolo,
    required this.descrizione,
    required this.conBambini,
    required this.fasceBambini,
    required this.inizio,
    required this.fine,
    required this.luogoNome,
    required this.indirizzo,
    required this.comune,
    required this.luogo,
    required this.geohash4,
    required this.maxPartecipanti,
    required this.numeroPartecipanti,
    required this.gratuito,
    required this.notaCosto,
    required this.stato,
    this.motivoAnnullamento = '',
    this.annullatoIl,
    this.cambioImportanteIl,
    this.creatoIl,
    this.aggiornatoIl,
  });

  static const String campoOrganizzatore = 'organizzatore';
  static const String campoTitolo = 'titolo';
  static const String campoDescrizione = 'descrizione';
  static const String campoConBambini = 'conBambini';
  static const String campoFasceBambini = 'fasceBambini';
  static const String campoInizio = 'inizio';
  static const String campoFine = 'fine';
  static const String campoLuogoNome = 'luogoNome';
  static const String campoIndirizzo = 'indirizzo';
  static const String campoComune = 'comune';
  static const String campoLuogo = 'luogo';
  static const String campoGeohash4 = 'geohash4';
  static const String campoLuogoPubblicoConfermato = 'luogoPubblicoConfermato';
  static const String campoMaxPartecipanti = 'maxPartecipanti';
  static const String campoNumeroPartecipanti = 'numeroPartecipanti';
  static const String campoGratuito = 'gratuito';
  static const String campoNotaCosto = 'notaCosto';
  static const String campoStato = 'stato';
  static const String campoMotivoAnnullamento = 'motivoAnnullamento';
  static const String campoAnnullatoIl = 'annullatoIl';
  static const String campoCambioImportanteIl = 'cambioImportanteIl';
  static const String campoCreatoIl = 'creatoIl';
  static const String campoAggiornatoIl = 'aggiornatoIl';

  /// Campo FACOLTATIVO (BUG-015), non in [campi]: uid dell'ultimo papà
  /// tolto dall'organizzatore (T6). Le regole lo vogliono nello stesso
  /// aggiornamento del -1, per sapere quale partecipazione è sparita.
  static const String campoUltimoRimosso = 'ultimoRimosso';

  /// Tutti e soli i campi del documento (le regole li vogliono esatti).
  static const List<String> campi = [
    campoOrganizzatore,
    campoTitolo,
    campoDescrizione,
    campoConBambini,
    campoFasceBambini,
    campoInizio,
    campoFine,
    campoLuogoNome,
    campoIndirizzo,
    campoComune,
    campoLuogo,
    campoGeohash4,
    campoLuogoPubblicoConfermato,
    campoMaxPartecipanti,
    campoNumeroPartecipanti,
    campoGratuito,
    campoNotaCosto,
    campoStato,
    campoMotivoAnnullamento,
    campoAnnullatoIl,
    campoCambioImportanteIl,
    campoCreatoIl,
    campoAggiornatoIl,
  ];

  final String id;

  /// Uid di chi organizza (→ `Percorsi.papaDi`). Non mostrarlo.
  final String organizzatore;
  final String titolo;
  final String descrizione;

  /// "Con bambini" (`true`) o "Solo papà" (`false`).
  final bool conBambini;

  /// Codici delle fasce d'età (`CostantiProfilo.fasceFigli`); vuota con
  /// [conBambini] = "tutte le età", sempre vuota per "Solo papà".
  final List<String> fasceBambini;
  final DateTime inizio;
  final DateTime fine;
  final String luogoNome;
  final String indirizzo;

  /// Nome del comune del luogo ("Parco Sempione · Milano").
  final String comune;

  /// Coordinate del luogo pubblico (per mappa e "Apri in Mappe").
  final Punto luogo;
  final String geohash4;
  final int maxPartecipanti;
  final int numeroPartecipanti;
  final bool gratuito;

  /// Nota sul costo ("Es. ingresso in piscina 5 €"), vuota se gratuito.
  final String notaCosto;
  final StatoEvento stato;
  final String motivoAnnullamento;
  final DateTime? annullatoIl;

  /// Ultimo cambio di data, ora, durata o luogo: banner e "Cambiato" per
  /// chi partecipava già (si confronta con `Partecipazione.iscrittoIl`).
  final DateTime? cambioImportanteIl;
  final DateTime? creatoIl;
  final DateTime? aggiornatoIl;

  // --- Proprietà calcolate (per il designer) ---

  int get postiLiberi =>
      (maxPartecipanti - numeroPartecipanti).clamp(0, maxPartecipanti);

  /// "Completo".
  bool get completo => numeroPartecipanti >= maxPartecipanti;

  /// "Ultimo posto".
  bool get ultimoPosto => postiLiberi == 1;

  bool get annullato => stato == StatoEvento.annullato;

  bool iniziato(DateTime adesso) => !adesso.isBefore(inizio);

  bool finito(DateTime adesso) => !adesso.isBefore(fine);

  /// Si può partecipare: attivo, non iniziato, con posti liberi.
  bool puoPartecipare(DateTime adesso) =>
      stato == StatoEvento.attivo && !iniziato(adesso) && !completo;

  /// Chat in sola lettura ("La chat è chiusa."): annullato, rimosso o
  /// finito da più di 7 giorni.
  bool chatChiusa(DateTime adesso) =>
      stato != StatoEvento.attivo ||
      !adesso.isBefore(fine.add(CostantiEventi.chatApertaDopoFine));

  /// "Cambiato": data o luogo cambiati DOPO [iscrittoIl].
  bool cambiatoDopo(DateTime? iscrittoIl) {
    final cambio = cambioImportanteIl;
    return cambio != null && iscrittoIl != null && cambio.isAfter(iscrittoIl);
  }

  String get idChat => idChatEvento(id);

  /// Da una mappa con le date già convertite in [DateTime] e il luogo già
  /// convertito in [Punto]. `null` se il documento è rotto.
  static Evento? fromMap(String id, Map<String, dynamic> m) {
    final organizzatore = m[campoOrganizzatore];
    final titolo = m[campoTitolo];
    final inizio = m[campoInizio];
    final fine = m[campoFine];
    final luogo = m[campoLuogo];
    final stato = StatoEvento.daCodice(m[campoStato]);
    final max = m[campoMaxPartecipanti];
    final numero = m[campoNumeroPartecipanti];
    if (organizzatore is! String ||
        titolo is! String ||
        inizio is! DateTime ||
        fine is! DateTime ||
        luogo is! Punto ||
        stato == null ||
        max is! int ||
        numero is! int) {
      return null;
    }
    String testo(String campo) {
      final v = m[campo];
      return v is String ? v : '';
    }

    DateTime? data(String campo) {
      final v = m[campo];
      return v is DateTime ? v : null;
    }

    final fasce = m[campoFasceBambini];
    return Evento(
      id: id,
      organizzatore: organizzatore,
      titolo: titolo,
      descrizione: testo(campoDescrizione),
      conBambini: m[campoConBambini] == true,
      fasceBambini: fasce is List ? [for (final f in fasce) '$f'] : const [],
      inizio: inizio,
      fine: fine,
      luogoNome: testo(campoLuogoNome),
      indirizzo: testo(campoIndirizzo),
      comune: testo(campoComune),
      luogo: luogo,
      geohash4: testo(campoGeohash4),
      maxPartecipanti: max,
      numeroPartecipanti: numero,
      gratuito: m[campoGratuito] == true,
      notaCosto: testo(campoNotaCosto),
      stato: stato,
      motivoAnnullamento: testo(campoMotivoAnnullamento),
      annullatoIl: data(campoAnnullatoIl),
      cambioImportanteIl: data(campoCambioImportanteIl),
      creatoIl: data(campoCreatoIl),
      aggiornatoIl: data(campoAggiornatoIl),
    );
  }

  /// I dati modificabili dell'evento (per precompilare la modifica).
  DatiEvento get dati => DatiEvento(
    titolo: titolo,
    descrizione: descrizione,
    conBambini: conBambini,
    fasceBambini: fasceBambini,
    inizio: inizio,
    fine: fine,
    luogoNome: luogoNome,
    indirizzo: indirizzo,
    comune: comune,
    luogo: luogo,
    maxPartecipanti: maxPartecipanti,
    gratuito: gratuito,
    notaCosto: notaCosto,
  );

  Evento copia({
    int? numeroPartecipanti,
    StatoEvento? stato,
    String? motivoAnnullamento,
  }) => Evento(
    id: id,
    organizzatore: organizzatore,
    titolo: titolo,
    descrizione: descrizione,
    conBambini: conBambini,
    fasceBambini: fasceBambini,
    inizio: inizio,
    fine: fine,
    luogoNome: luogoNome,
    indirizzo: indirizzo,
    comune: comune,
    luogo: luogo,
    geohash4: geohash4,
    maxPartecipanti: maxPartecipanti,
    numeroPartecipanti: numeroPartecipanti ?? this.numeroPartecipanti,
    gratuito: gratuito,
    notaCosto: notaCosto,
    stato: stato ?? this.stato,
    motivoAnnullamento: motivoAnnullamento ?? this.motivoAnnullamento,
    annullatoIl: annullatoIl,
    cambioImportanteIl: cambioImportanteIl,
    creatoIl: creatoIl,
    aggiornatoIl: aggiornatoIl,
  );

  @override
  bool operator ==(Object other) =>
      other is Evento &&
      other.id == id &&
      other.aggiornatoIl == aggiornatoIl &&
      other.numeroPartecipanti == numeroPartecipanti &&
      other.stato == stato &&
      other.titolo == titolo &&
      other.inizio == inizio &&
      other.fine == fine;

  @override
  int get hashCode =>
      Object.hash(id, aggiornatoIl, numeroPartecipanti, stato, inizio);

  /// Niente titolo, uid o coordinate nei log (§7.6).
  @override
  String toString() => 'Evento(${stato.name})';
}

/// I campi che l'organizzatore sceglie (creazione e modifica), già
/// ripuliti e validi (vedi `BozzaEvento`).
class DatiEvento {
  const DatiEvento({
    required this.titolo,
    required this.descrizione,
    required this.conBambini,
    required this.fasceBambini,
    required this.inizio,
    required this.fine,
    required this.luogoNome,
    required this.indirizzo,
    required this.comune,
    required this.luogo,
    required this.maxPartecipanti,
    required this.gratuito,
    required this.notaCosto,
  });

  final String titolo;
  final String descrizione;
  final bool conBambini;
  final List<String> fasceBambini;
  final DateTime inizio;
  final DateTime fine;
  final String luogoNome;
  final String indirizzo;
  final String comune;

  /// Già arrotondato a 5 decimali (`arrotondaLuogo`).
  final Punto luogo;
  final int maxPartecipanti;
  final bool gratuito;
  final String notaCosto;

  /// Geohash di 4 caratteri del luogo (coerente con [luogo]).
  String get geohash4 => codificaGeohash(luogo, CostantiEventi.precisioneCelle);

  /// Cambiano data, ora, durata o luogo rispetto a [prima]? (→
  /// `cambioImportanteIl`, §3.6).
  bool cambioImportanteRispetto(DatiEvento prima) =>
      inizio != prima.inizio ||
      fine != prima.fine ||
      luogo.latitudine != prima.luogo.latitudine ||
      luogo.longitudine != prima.luogo.longitudine;

  @override
  String toString() => 'DatiEvento()';
}

/// Campi del contatore di creazione in `utenti/{uid}` (eventi.md §5.3), con
/// lo stesso schema del contatore delle richieste di contatto. In più
/// [campoUltimoEvento] (come `ultimaRichiesta` per BUG-008): l'id
/// dell'evento contato, così in un batch un solo +1 non può coprire due
/// eventi.
abstract final class CampiContatoreEventi {
  static const String campoEventiGiorno = 'eventiGiorno';
  static const String campoEventiNelGiorno = 'eventiNelGiorno';
  static const String campoUltimoEvento = 'ultimoEvento';
}

/// Nuovo valore del contatore di creazione dopo un evento, oppure `null` se
/// oggi (giorno UTC) ne sono già stati creati 3.
({DateTime giorno, int numero})? contatoreDopoEvento({
  required DateTime? giorno,
  required int? nelGiorno,
  required DateTime ora,
}) {
  DateTime mezzanotte(DateTime d) {
    final u = d.toUtc();
    return DateTime.utc(u.year, u.month, u.day);
  }

  final oggi = mezzanotte(ora);
  final precedente = giorno != null && mezzanotte(giorno) == oggi
      ? (nelGiorno ?? 0)
      : 0;
  if (precedente >= CostantiEventi.eventiMassimiAlGiorno) return null;
  return (giorno: oggi, numero: precedente + 1);
}

/// Arrotonda le coordinate del luogo a 5 decimali (~1 m, §5.1).
Punto arrotondaLuogo(Punto p) {
  double r(double v) =>
      double.parse(v.toStringAsFixed(CostantiEventi.decimaliLuogo));
  return Punto(r(p.latitudine), r(p.longitudine));
}

/// Una partecipazione `eventi/{id}/partecipanti/{uid}` (§5.2).
class Partecipazione {
  const Partecipazione({required this.uid, required this.iscrittoIl});

  static const String campoUid = 'uid';
  static const String campoIscrittoIl = 'iscrittoIl';

  final String uid;

  /// Ora del server dell'iscrizione (`null` finché non confermata).
  final DateTime? iscrittoIl;

  static Partecipazione? fromMap(Map<String, dynamic> m) {
    final uid = m[campoUid];
    if (uid is! String) return null;
    final iscritto = m[campoIscrittoIl];
    return Partecipazione(
      uid: uid,
      iscrittoIl: iscritto is DateTime ? iscritto : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Partecipazione &&
      other.uid == uid &&
      other.iscrittoIl == iscrittoIl;

  @override
  int get hashCode => Object.hash(uid, iscrittoIl);

  @override
  String toString() => 'Partecipazione()';
}
