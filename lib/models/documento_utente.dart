import '../core/geo/vicinanza.dart' show raggioNormalizzato;
import 'versioni_consensi.dart';

/// Il documento privato `utenti/{uid}` (modello-dati.md §3).
///
/// Contiene la dichiarazione di maggiore età e i consensi con versione e data.
/// L'email NON è qui: resta solo in Firebase Auth (minimizzazione dei dati).
///
/// Le date sono `DateTime?` perché, subito dopo una scrittura, Firestore
/// mostra il documento in locale prima che il server abbia assegnato l'ora
/// (`serverTimestamp`): in quel breve momento la data vale `null`.
/// La conversione da/verso il tipo `Timestamp` di Firestore la fa il
/// repository in `lib/services/`, così questa classe resta pura Dart.
class DocumentoUtente {
  /// Crea il documento con tutti i campi.
  const DocumentoUtente({
    required this.maggiorenne,
    required this.maggiorenneDichiaratoIl,
    required this.informativaVersione,
    required this.informativaAccettataIl,
    required this.terminiVersione,
    required this.terminiAccettatiIl,
    required this.creatoIl,
    required this.aggiornatoIl,
    this.cittaManuale,
    this.raggioKm,
    this.richiesteGiorno,
    this.richiesteNelGiorno,
  });

  /// Nomi dei campi in Firestore (usati anche dalle regole di sicurezza).
  static const String campoMaggiorenne = 'maggiorenne';
  static const String campoMaggiorenneDichiaratoIl = 'maggiorenneDichiaratoIl';
  static const String campoInformativaVersione = 'informativaVersione';
  static const String campoInformativaAccettataIl = 'informativaAccettataIl';
  static const String campoTerminiVersione = 'terminiVersione';
  static const String campoTerminiAccettatiIl = 'terminiAccettatiIl';
  static const String campoCreatoIl = 'creatoIl';
  static const String campoAggiornatoIl = 'aggiornatoIl';

  /// Campo privato facoltativo aggiunto in M1 (profilo.md §5.6).
  static const String campoCittaManuale = 'cittaManuale';

  /// Campo privato facoltativo aggiunto in M2 (papa-vicini.md §8.2):
  /// raggio di ricerca scelto, solo `5`, `10` o `25`.
  static const String campoRaggioKm = 'raggioKm';

  /// Campi privati facoltativi aggiunti in M3 (contatti.md §5.2): il giorno
  /// (mezzanotte UTC) e il numero di nuove richieste di contatto inviate in
  /// quel giorno (1–20). Servono al limite di 20 richieste al giorno.
  static const String campoRichiesteGiorno = 'richiesteGiorno';
  static const String campoRichiesteNelGiorno = 'richiesteNelGiorno';

  /// Campo privato aggiunto con la correzione di BUG-008: l'id della coppia
  /// (`contatti/{idCoppia}`) dell'ultima richiesta contata. Si scrive
  /// insieme al +1 del contatore e le regole controllano che sia l'id della
  /// richiesta creata nella stessa scrittura: così un +1 vale una sola
  /// richiesta. Non serve all'interfaccia, per questo non è un campo della
  /// classe.
  static const String campoUltimaRichiesta = 'ultimaRichiesta';

  /// Elenco completo dei campi ammessi in M0 (nessun altro è consentito).
  static const List<String> campi = [
    campoMaggiorenne,
    campoMaggiorenneDichiaratoIl,
    campoInformativaVersione,
    campoInformativaAccettataIl,
    campoTerminiVersione,
    campoTerminiAccettatiIl,
    campoCreatoIl,
    campoAggiornatoIl,
  ];

  /// Deve essere sempre `true` (le regole rifiutano `false`).
  final bool maggiorenne;
  final DateTime? maggiorenneDichiaratoIl;

  /// Versione dell'informativa accettata (es. `2026-12-provvisoria`).
  final String informativaVersione;
  final DateTime? informativaAccettataIl;

  /// Versione dei termini accettati (es. `2026-12-provvisori`).
  final String terminiVersione;
  final DateTime? terminiAccettatiIl;

  /// Data di creazione: assegnata dal server, poi immutabile.
  final DateTime? creatoIl;

  /// Data dell'ultima scrittura, assegnata dal server.
  final DateTime? aggiornatoIl;

  /// M1: `true` se la zona del profilo è stata scelta a mano, `false` se
  /// viene dalla posizione, `null` se il campo non c'è (documenti di M0).
  final bool? cittaManuale;

  /// M2: raggio salvato così com'è nel documento (`null` se assente o non
  /// intero). Per l'interfaccia usare [raggioKmEffettivo].
  final int? raggioKm;

  /// M3: mezzanotte UTC del giorno dell'ultima richiesta di contatto
  /// (`null` se il campo non c'è: nessuna richiesta mai inviata).
  final DateTime? richiesteGiorno;

  /// M3: richieste inviate in [richiesteGiorno] (`null` se assente).
  final int? richiesteNelGiorno;

  /// Raggio da usare: quello salvato se ammesso (5, 10, 25), altrimenti 10
  /// (campo assente, dato vecchio o manomesso, §9).
  int get raggioKmEffettivo => raggioNormalizzato(raggioKm);

  /// `true` se l'utente è maggiorenne e ha accettato le versioni CORRENTI
  /// di informativa e termini. Se è `false` l'utente va in stato S3 (Consensi).
  bool get consensiCorrenti =>
      maggiorenne &&
      informativaVersione == VersioniConsensi.informativa &&
      terminiVersione == VersioniConsensi.termini;

  /// Crea il documento da una mappa letta da Firestore.
  ///
  /// Le date devono essere già convertite in `DateTime` (o `null`).
  /// Se un campo manca o ha un tipo sbagliato usa un valore "sicuro"
  /// (`false` o stringa vuota) che rende `consensiCorrenti == false`:
  /// meglio chiedere di nuovo il consenso che lasciar passare dati rotti.
  factory DocumentoUtente.fromMap(Map<String, dynamic> mappa) {
    DateTime? data(String campo) {
      final valore = mappa[campo];
      return valore is DateTime ? valore : null;
    }

    String testo(String campo) {
      final valore = mappa[campo];
      return valore is String ? valore : '';
    }

    return DocumentoUtente(
      maggiorenne: mappa[campoMaggiorenne] == true,
      maggiorenneDichiaratoIl: data(campoMaggiorenneDichiaratoIl),
      informativaVersione: testo(campoInformativaVersione),
      informativaAccettataIl: data(campoInformativaAccettataIl),
      terminiVersione: testo(campoTerminiVersione),
      terminiAccettatiIl: data(campoTerminiAccettatiIl),
      creatoIl: data(campoCreatoIl),
      aggiornatoIl: data(campoAggiornatoIl),
      cittaManuale: mappa[campoCittaManuale] is bool
          ? mappa[campoCittaManuale] as bool
          : null,
      raggioKm: mappa[campoRaggioKm] is int
          ? mappa[campoRaggioKm] as int
          : null,
      richiesteGiorno: data(campoRichiesteGiorno),
      richiesteNelGiorno: mappa[campoRichiesteNelGiorno] is int
          ? mappa[campoRichiesteNelGiorno] as int
          : null,
    );
  }

  /// Trasforma il documento in mappa (date come `DateTime`).
  ///
  /// Nota: per SCRIVERE su Firestore il repository non usa queste date ma
  /// l'ora del server, perché le regole richiedono `data == request.time`.
  Map<String, dynamic> toMap() {
    return {
      campoMaggiorenne: maggiorenne,
      campoMaggiorenneDichiaratoIl: maggiorenneDichiaratoIl,
      campoInformativaVersione: informativaVersione,
      campoInformativaAccettataIl: informativaAccettataIl,
      campoTerminiVersione: terminiVersione,
      campoTerminiAccettatiIl: terminiAccettatiIl,
      campoCreatoIl: creatoIl,
      campoAggiornatoIl: aggiornatoIl,
      if (cittaManuale != null) campoCittaManuale: cittaManuale,
      if (raggioKm != null) campoRaggioKm: raggioKm,
      if (richiesteGiorno != null) campoRichiesteGiorno: richiesteGiorno,
      if (richiesteNelGiorno != null)
        campoRichiesteNelGiorno: richiesteNelGiorno,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is DocumentoUtente &&
      other.maggiorenne == maggiorenne &&
      other.maggiorenneDichiaratoIl == maggiorenneDichiaratoIl &&
      other.informativaVersione == informativaVersione &&
      other.informativaAccettataIl == informativaAccettataIl &&
      other.terminiVersione == terminiVersione &&
      other.terminiAccettatiIl == terminiAccettatiIl &&
      other.creatoIl == creatoIl &&
      other.aggiornatoIl == aggiornatoIl &&
      other.cittaManuale == cittaManuale &&
      other.raggioKm == raggioKm &&
      other.richiesteGiorno == richiesteGiorno &&
      other.richiesteNelGiorno == richiesteNelGiorno;

  @override
  int get hashCode => Object.hash(
    maggiorenne,
    maggiorenneDichiaratoIl,
    informativaVersione,
    informativaAccettataIl,
    terminiVersione,
    terminiAccettatiIl,
    creatoIl,
    aggiornatoIl,
    cittaManuale,
    raggioKm,
    richiesteGiorno,
    richiesteNelGiorno,
  );

  @override
  String toString() => 'DocumentoUtente(${toMap()})';
}
