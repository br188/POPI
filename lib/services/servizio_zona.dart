// Logica della zona di casa (profilo.md §4, citta-ricerca.md §3.5): unisce
// posizione, geocodifica ed elenco dei comuni e fa l'arrotondamento. È codice
// puro Dart sopra interfacce, quindi si prova con servizi finti.

import 'dart:async';
import 'dart:developer' as developer;

import '../core/geo/geohash.dart';
import '../core/validazione/testo_sicuro.dart';
import '../core/validazione/validatori_profilo.dart';
import '../models/comune.dart';
import '../models/costanti_citta.dart';
import '../models/costanti_profilo.dart';
import '../models/errore_profilo.dart';
import '../models/zona.dart';
import 'elenco_comuni.dart';
import 'servizio_geocodifica.dart';
import 'servizio_posizione.dart';

/// Il risultato dell'arrotondamento: solo geohash, nessuna coordinata letta.
class Arrotondamento {
  const Arrotondamento(this.geohash5, this.centroCella6);

  /// Geohash di 5 caratteri: l'unico valore che verrà salvato.
  final String geohash5;

  /// Centro della cella di 6 caratteri: l'unico punto che va al geocoder.
  final Punto centroCella6;
}

/// Arrotonda subito un punto letto (§4.2): geohash 6 (solo qui dentro) →
/// geohash 5 e centro della cella 6. Il punto letto non esce da questa funzione.
Arrotondamento arrotonda(Punto letto) {
  final geohash6 =
      codificaGeohash(letto, CostantiProfilo.precisioneGeohashIntermedio);
  return Arrotondamento(
    geohash6.substring(0, CostantiProfilo.precisioneGeohash),
    centroGeohash(geohash6),
  );
}

/// UNA lettura della posizione già arrotondata (profilo.md §4.1), comune alla
/// zona di casa e alla barra della città.
///
/// Passi: servizi accesi? → permesso (chiesto solo se serve) → una lettura a
/// precisione bassa entro [attesa] → arrotondamento. Lancia solo
/// [EccezioneProfilo]: `localizzazioneSpenta`, `permessoPosizioneNegato`,
/// `permessoPosizioneNegatoPerSempre`, `posizioneNonTrovata`, `sconosciuto`.
Future<Arrotondamento> leggiPosizioneArrotondata(
  ServizioPosizione posizione, {
  required Duration attesa,
}) async {
  try {
    if (!await posizione.serviziAttivi()) {
      throw const EccezioneProfilo(ErroreProfilo.localizzazioneSpenta);
    }
    var permesso = await posizione.statoPermesso();
    if (permesso == PermessoPosizione.daChiedere) {
      permesso = await posizione.richiediPermesso();
    }
    switch (permesso) {
      case PermessoPosizione.daChiedere:
        throw const EccezioneProfilo(ErroreProfilo.permessoPosizioneNegato);
      case PermessoPosizione.negatoPerSempre:
        throw const EccezioneProfilo(
            ErroreProfilo.permessoPosizioneNegatoPerSempre);
      case PermessoPosizione.concesso:
        break;
    }
    // Lettura e arrotondamento nella stessa espressione: il punto letto
    // non viene assegnato a nessuna variabile che sopravviva al calcolo.
    return arrotonda(await posizione.leggiUnaVolta(attesa: attesa));
  } on EccezioneProfilo {
    rethrow;
  } on TimeoutException {
    throw const EccezioneProfilo(ErroreProfilo.posizioneNonTrovata);
  } catch (e) {
    // Mai le coordinate nel log: solo il tipo dell'errore.
    developer.log('leggiPosizione: ${e.runtimeType}', name: 'popi.zona');
    throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
  }
}

/// Trasforma un comune dell'elenco nella zona di casa "scelta da te"
/// (citta-ricerca.md §3.5): geohash 5 del centro del comune, nessun
/// quartiere, origine manuale (`cittaManuale: true`).
Zona zonaDaComune(Comune comune) => Zona(
      citta: _accorcia(comune.nome, CostantiProfilo.cittaMassimo)!,
      provincia: comune.provincia,
      paese: comune.paese,
      geohash: codificaGeohash(comune.punto, CostantiProfilo.precisioneGeohash),
      origine: OrigineZona.manuale,
    );

/// Ricava la zona di casa dalla posizione e cerca i comuni.
class ServizioZona {
  ServizioZona(
    this._posizione,
    this._geocodifica, {
    required this._elenco,
    this.attesaPosizione = CostantiProfilo.attesaPosizione,
  });

  final ServizioPosizione _posizione;
  final ServizioGeocodifica _geocodifica;
  final Future<ElencoComuni> Function() _elenco;

  final Duration attesaPosizione;

  /// "Usa la mia posizione" della schermata Zona di casa (§3.5).
  ///
  /// Lettura e arrotondamento come [leggiPosizioneArrotondata], poi
  /// geocodifica inversa del centro della cella 6 (città e quartiere). Se la
  /// geocodifica non trova la città (o la rete manca), la zona è il **comune
  /// più vicino** dell'elenco, senza quartiere, purché entro 30 km.
  /// Lancia solo [EccezioneProfilo]: `localizzazioneSpenta`,
  /// `permessoPosizioneNegato`, `permessoPosizioneNegatoPerSempre`,
  /// `posizioneNonTrovata`, `cittaNonRiconosciuta` (nessun comune entro
  /// 30 km), `sconosciuto`.
  Future<Zona> zonaDallaPosizione() async {
    final arrotondato =
        await leggiPosizioneArrotondata(_posizione, attesa: attesaPosizione);

    LuogoGeocodificato? luogo;
    try {
      luogo = await _geocodifica.inversa(arrotondato.centroCella6);
    } on EccezioneProfilo catch (e) {
      // Senza rete o con un errore del geocoder si ripiega sull'elenco.
      developer.log('geocodifica: ${e.errore.name}', name: 'popi.zona');
    }
    final zona = _zonaDa(luogo, geohash: arrotondato.geohash5);
    if (zona != null) return zona;

    final ElencoComuni elenco;
    try {
      elenco = await _elenco();
    } catch (e) {
      developer.log('elencoComuni: ${e.runtimeType}', name: 'popi.zona');
      throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
    }
    final vicino = elenco.piuVicino(centroGeohash(arrotondato.geohash5));
    if (vicino == null || vicino.km > CostantiCitta.distanzaMassimaComuneKm) {
      throw const EccezioneProfilo(ErroreProfilo.cittaNonRiconosciuta);
    }
    // Il geohash resta quello della posizione (precisione "di quartiere");
    // il nome viene dall'elenco. Origine: posizione.
    return Zona(
      citta: _accorcia(vicino.comune.nome, CostantiProfilo.cittaMassimo)!,
      provincia: vicino.comune.provincia,
      paese: vicino.comune.paese,
      geohash: arrotondato.geohash5,
      origine: OrigineZona.posizione,
    );
  }

  /// "Cerca il tuo comune" (§3.5): suggerimenti dall'elenco incluso
  /// nell'app (al massimo 8, ordinati come §5.3), già trasformati in zone con
  /// il geohash 5 del centro del comune. Nessuna rete, nessuna geocodifica.
  /// Lista vuota se il testo ha meno di 2 caratteri o nessun comune
  /// corrisponde. Lancia solo [EccezioneProfilo] (`sconosciuto` se l'elenco
  /// non si carica).
  Future<List<Zona>> cercaCitta(String testo) async {
    final ElencoComuni elenco;
    try {
      elenco = await _elenco();
    } catch (e) {
      developer.log('elencoComuni: ${e.runtimeType}', name: 'popi.zona');
      throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
    }
    return [for (final c in elenco.cerca(testo)) zonaDaComune(c)];
  }

  /// Costruisce una zona valida da un luogo del geocoder, oppure `null` se
  /// mancano città o paese. Città e quartiere oltre 60 caratteri vengono
  /// accorciati.
  Zona? _zonaDa(LuogoGeocodificato? luogo, {required String geohash}) {
    if (luogo == null) return null;
    final citta = _accorcia(luogo.citta, CostantiProfilo.cittaMassimo);
    final paese = luogo.paese?.trim().toUpperCase();
    if (citta == null || paese == null || !paeseValido(paese)) return null;
    return Zona(
      citta: citta,
      quartiere: _accorcia(luogo.quartiere, CostantiProfilo.quartiereMassimo),
      provincia: luogo.provincia,
      paese: paese,
      geohash: geohash,
      origine: OrigineZona.posizione,
    );
  }
}

String? _accorcia(String? testo, int massimo) {
  // BUG-010: i caratteri di controllo, di direzione e invisibili si tolgono
  // anche dai nomi restituiti dal geocoder.
  final t = testo == null ? null : togliCaratteriVietati(testo).trim();
  if (t == null || t.isEmpty) return null;
  final rune = t.runes;
  return rune.length <= massimo
      ? t
      : String.fromCharCodes(rune.take(massimo)).trim();
}
