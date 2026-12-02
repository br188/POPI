import 'costanti_profilo.dart';

/// Il documento pubblico `profili/{uid}` (profilo.md §5.5).
///
/// È quello che gli altri papà vedono. Non contiene MAI coordinate, email o
/// dati dei figli diversi da numero e fasce d'età.
///
/// Come per `DocumentoUtente`, le date sono `DateTime?` (il repository
/// converte i `Timestamp` di Firestore) e la classe resta pura Dart.
class Profilo {
  const Profilo({
    required this.nomeVisualizzato,
    required this.fotoAggiornataIl,
    required this.presentazione,
    required this.interessi,
    required this.figliNumero,
    required this.figliFasce,
    required this.citta,
    required this.quartiere,
    required this.paese,
    required this.geohash,
    required this.visibile,
    required this.sospeso,
    required this.completo,
    required this.creatoIl,
    required this.aggiornatoIl,
    required this.identitaCambiataIl,
  });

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

  /// Tutti e soli i campi ammessi (§5.5): nessun altro è consentito.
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
  ];

  /// Campi "di identità": cambiarli è consentito una volta ogni 24 ore (§7.8).
  static const List<String> campiIdentita = [
    campoNomeVisualizzato,
    campoCitta,
    campoPaese,
    campoGeohash,
  ];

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

  final String citta;

  /// `null` = quartiere non mostrato o non disponibile.
  final String? quartiere;

  /// Codice ISO 3166-1 alfa-2 maiuscolo (es. `IT`).
  final String paese;

  /// Geohash di 5 caratteri (~5 km). Non mostrarlo mai nell'interfaccia.
  final String geohash;

  /// `false` = profilo nascosto agli altri papà.
  final bool visibile;

  /// `true` = sospeso da Bruno dalla console. Il client non lo cambia mai.
  final bool sospeso;

  /// Sempre `true` in M1 (il documento si crea a fine onboarding).
  final bool completo;

  final DateTime? creatoIl;
  final DateTime? aggiornatoIl;

  /// Ultimo cambio di nome o zona (§7.8).
  final DateTime? identitaCambiataIl;

  /// `true` se il profilo ha una foto.
  bool get haFoto => fotoAggiornataIl != null;

  /// Data dalla quale si potranno cambiare di nuovo nome e zona, oppure
  /// `null` se si possono cambiare già adesso ([adesso]).
  DateTime? identitaBloccataFinoA(DateTime adesso) {
    final ultimo = identitaCambiataIl;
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
      citta: testo(campoCitta),
      quartiere: quartiere is String ? quartiere : null,
      paese: testo(campoPaese),
      geohash: testo(campoGeohash),
      visibile: mappa[campoVisibile] == true,
      sospeso: mappa[campoSospeso] != false,
      completo: mappa[campoCompleto] == true,
      creatoIl: data(campoCreatoIl),
      aggiornatoIl: data(campoAggiornatoIl),
      identitaCambiataIl: data(campoIdentitaCambiataIl),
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
      campoCitta: citta,
      campoQuartiere: quartiere,
      campoPaese: paese,
      campoGeohash: geohash,
      campoVisibile: visibile,
      campoSospeso: sospeso,
      campoCompleto: completo,
      campoCreatoIl: creatoIl,
      campoAggiornatoIl: aggiornatoIl,
      campoIdentitaCambiataIl: identitaCambiataIl,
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
      'Profilo($nomeVisualizzato, $citta, completo: $completo, '
      'visibile: $visibile, sospeso: $sospeso)';
}
