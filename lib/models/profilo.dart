import 'costanti_profilo.dart';

/// Il documento pubblico `profili/{uid}` (profilo.md §5.5).
///
/// È quello che gli altri papà vedono. Non contiene MAI coordinate, email o
/// dati dei figli diversi da numero e fasce d'età.
///
/// Come per `DocumentoUtente`, le date sono `DateTime?` (il repository
/// converte i `Timestamp` di Firestore) e la classe resta pura Dart.
///
/// P5.0 (citta-ricerca.md §6.1): la **zona di casa è facoltativa**. Senza
/// zona `cittaCasa`, `paese`, `geohash` e `quartiere` sono tutti `null`
/// ([haZona] è `false`) e il profilo non compare tra i papà vicini.
class Profilo {
  const Profilo({
    required this.nomeVisualizzato,
    required this.fotoAggiornataIl,
    required this.presentazione,
    required this.interessi,
    required this.figliNumero,
    required this.figliFasce,
    required String? citta,
    required this.quartiere,
    required this.paese,
    required this.geohash,
    required this.visibile,
    required this.sospeso,
    required this.completo,
    required this.creatoIl,
    required this.aggiornatoIl,
    required this.identitaCambiataIl,
    this.zonaCambiataIl,
  }) : cittaCasa = citta;

  // Nomi dei campi in Firestore (le regole usano gli stessi).
  static const String campoNomeVisualizzato = 'nomeVisualizzato';
  static const String campoFotoAggiornataIl = 'fotoAggiornataIl';
  static const String campoPresentazione = 'presentazione';
  static const String campoInteressi = 'interessi';
  static const String campoFigliNumero = 'figliNumero';
  static const String campoFigliFasce = 'figliFasce';
  static const String campoCitta = 'citta';
  static const String campoQuartiere = 'quartiere';
  static const String campoPaese = 'paese';
  static const String campoGeohash = 'geohash';
  static const String campoVisibile = 'visibile';
  static const String campoSospeso = 'sospeso';
  static const String campoCompleto = 'completo';
  static const String campoCreatoIl = 'creatoIl';
  static const String campoAggiornatoIl = 'aggiornatoIl';
  static const String campoIdentitaCambiataIl = 'identitaCambiataIl';
  static const String campoZonaCambiataIl = 'zonaCambiataIl';

  /// Tutti e soli i campi ammessi (§5.5 e, da P5.0, `zonaCambiataIl`):
  /// nessun altro è consentito. `zonaCambiataIl` può mancare nei documenti
  /// creati prima di P5.0 (vale `null`).
  static const List<String> campi = [
    campoNomeVisualizzato,
    campoFotoAggiornataIl,
    campoPresentazione,
    campoInteressi,
    campoFigliNumero,
    campoFigliFasce,
    campoCitta,
    campoQuartiere,
    campoPaese,
    campoGeohash,
    campoVisibile,
    campoSospeso,
    campoCompleto,
    campoCreatoIl,
    campoAggiornatoIl,
    campoIdentitaCambiataIl,
    campoZonaCambiataIl,
  ];

  /// Campi "di identità": cambiarli è consentito una volta ogni 24 ore
  /// (§7.8). Da P5.0 solo il nome: la zona ha un suo limite
  /// ([campiZona], `zonaCambiataIl`).
  static const List<String> campiIdentita = [campoNomeVisualizzato];

  /// Campi della zona di casa: tutti valorizzati o tutti `null` (con il
  /// quartiere), citta-ricerca.md §6.1.
  static const List<String> campiZona = [campoCitta, campoPaese, campoGeohash];

  final String nomeVisualizzato;

  /// `null` = nessuna foto. La foto è sempre in Storage `profili/{uid}/foto.jpg`.
  final DateTime? fotoAggiornataIl;

  /// Può essere vuota.
  final String presentazione;

  /// Codici di [CostantiProfilo.interessi].
  final List<String> interessi;

  /// `null` = "Preferisco non dirlo".
  final int? figliNumero;

  /// Codici di [CostantiProfilo.fasceFigli].
  final List<String> figliFasce;

  /// Città della zona di casa, `null` = nessuna zona di casa (P5.0).
  final String? cittaCasa;

  /// Città da mostrare: stringa vuota se non c'è la zona di casa.
  ///
  /// Mantenuta per le schermate di M1–M4; nelle nuove usare [haZona] e
  /// [cittaCasa] (citta-ricerca.md §3.7: senza zona la riga non compare).
  String get citta => cittaCasa ?? '';

  /// `null` = quartiere non mostrato, non disponibile o nessuna zona.
  final String? quartiere;

  /// Codice ISO 3166-1 alfa-2 maiuscolo (es. `IT`), `null` senza zona.
  final String? paese;

  /// Geohash di 5 caratteri (~5 km), `null` senza zona. Non mostrarlo mai
  /// nell'interfaccia.
  final String? geohash;

  /// `false` = profilo nascosto agli altri papà.
  final bool visibile;

  /// `true` = sospeso da Bruno dalla console. Il client non lo cambia mai.
  final bool sospeso;

  /// Sempre `true` in M1 (il documento si crea a fine onboarding).
  final bool completo;

  final DateTime? creatoIl;
  final DateTime? aggiornatoIl;

  /// Ultimo cambio del nome (§7.8). Prima di P5.0 contava anche la zona.
  final DateTime? identitaCambiataIl;

  /// Ultima volta che la zona di casa è stata impostata o cambiata (P5.0,
  /// citta-ricerca.md §6.1). Togliere la zona non la cambia. `null` se mai
  /// impostata dopo P5.0.
  final DateTime? zonaCambiataIl;

  /// `true` se il profilo ha una foto.
  bool get haFoto => fotoAggiornataIl != null;

  /// `true` se c'è la zona di casa. Si guarda solo la città: le regole
  /// garantiscono che città, paese e geohash siano tutti presenti o tutti
  /// `null`, e nei profili degli altri papà il geohash è tolto (`PapaVicino`).
  bool get haZona => cittaCasa != null;

  /// Data dalla quale si potrà cambiare di nuovo il nome, oppure `null` se
  /// si può cambiare già adesso ([adesso]).
  DateTime? identitaBloccataFinoA(DateTime adesso) =>
      _bloccatoFinoA(identitaCambiataIl, adesso);

  /// Data dalla quale si potrà impostare o cambiare di nuovo la zona di casa
  /// ("Potrai cambiare la zona dopo il [data e ora]."), oppure `null`.
  /// Togliere la zona è sempre possibile.
  DateTime? zonaBloccataFinoA(DateTime adesso) =>
      _bloccatoFinoA(zonaCambiataIl, adesso);

  static DateTime? _bloccatoFinoA(DateTime? ultimo, DateTime adesso) {
    if (ultimo == null) return null;
    final sblocco = ultimo.add(CostantiProfilo.intervalloCambioIdentita);
    return adesso.isBefore(sblocco) ? sblocco : null;
  }

  /// Crea il profilo da una mappa letta da Firestore (date già `DateTime`).
  ///
  /// Campi mancanti o di tipo sbagliato diventano valori "sicuri": in
  /// particolare `completo` e `visibile` diventano `false` e `sospeso` `true`,
  /// così un documento rotto non viene trattato come un profilo valido.
  factory Profilo.fromMap(Map<String, dynamic> mappa) {
    DateTime? data(String campo) {
      final valore = mappa[campo];
      return valore is DateTime ? valore : null;
    }

    String testo(String campo) {
      final valore = mappa[campo];
      return valore is String ? valore : '';
    }

    String? testoOppureNull(String campo) {
      final valore = mappa[campo];
      return valore is String && valore.isNotEmpty ? valore : null;
    }

    List<String> lista(String campo) {
      final valore = mappa[campo];
      return valore is List
          ? List.unmodifiable(valore.whereType<String>())
          : const [];
    }

    final quartiere = mappa[campoQuartiere];
    final figli = mappa[campoFigliNumero];
    return Profilo(
      nomeVisualizzato: testo(campoNomeVisualizzato),
      fotoAggiornataIl: data(campoFotoAggiornataIl),
      presentazione: testo(campoPresentazione),
      interessi: lista(campoInteressi),
      figliNumero: figli is int ? figli : null,
      figliFasce: lista(campoFigliFasce),
      citta: testoOppureNull(campoCitta),
      quartiere: quartiere is String ? quartiere : null,
      paese: testoOppureNull(campoPaese),
      geohash: testoOppureNull(campoGeohash),
      visibile: mappa[campoVisibile] == true,
      sospeso: mappa[campoSospeso] != false,
      completo: mappa[campoCompleto] == true,
      creatoIl: data(campoCreatoIl),
      aggiornatoIl: data(campoAggiornatoIl),
      identitaCambiataIl: data(campoIdentitaCambiataIl),
      zonaCambiataIl: data(campoZonaCambiataIl),
    );
  }

  /// Trasforma il profilo in mappa (date come `DateTime`).
  ///
  /// Nota: per SCRIVERE su Firestore il repository non usa queste date ma
  /// l'ora del server (le regole richiedono `== request.time`).
  Map<String, dynamic> toMap() {
    return {
      campoNomeVisualizzato: nomeVisualizzato,
      campoFotoAggiornataIl: fotoAggiornataIl,
      campoPresentazione: presentazione,
      campoInteressi: interessi,
      campoFigliNumero: figliNumero,
      campoFigliFasce: figliFasce,
      campoCitta: cittaCasa,
      campoQuartiere: quartiere,
      campoPaese: paese,
      campoGeohash: geohash,
      campoVisibile: visibile,
      campoSospeso: sospeso,
      campoCompleto: completo,
      campoCreatoIl: creatoIl,
      campoAggiornatoIl: aggiornatoIl,
      campoIdentitaCambiataIl: identitaCambiataIl,
      campoZonaCambiataIl: zonaCambiataIl,
    };
  }

  @override
  bool operator ==(Object other) {
    if (other is! Profilo) return false;
    final a = toMap();
    final b = other.toMap();
    for (final campo in campi) {
      final x = a[campo];
      final y = b[campo];
      if (x is List && y is List) {
        if (x.length != y.length) return false;
        for (var i = 0; i < x.length; i++) {
          if (x[i] != y[i]) return false;
        }
      } else if (x != y) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(
        campi.map((c) {
          final v = toMap()[c];
          return v is List ? Object.hashAll(v) : v;
        }),
      );

  /// Niente geohash nel testo: evita che finisca nei log.
  @override
  String toString() =>
      'Profilo($nomeVisualizzato, ${cittaCasa ?? 'senza zona'}, completo: $completo, '
      'visibile: $visibile, sospeso: $sospeso)';
}
