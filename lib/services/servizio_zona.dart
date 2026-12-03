// Logica della zona (profilo.md §4): unisce posizione e geocodifica e fa
// l'arrotondamento. È codice puro Dart sopra due interfacce, quindi si prova
// con servizi finti (CP11, CP12, CP14, CP36).

import 'dart:async';
import 'dart:developer' as developer;

import '../core/geo/geohash.dart';
import '../core/validazione/testo_sicuro.dart';
import '../core/validazione/validatori_profilo.dart';
import '../models/costanti_profilo.dart';
import '../models/errore_profilo.dart';
import '../models/zona.dart';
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

/// Ricava la zona dalla posizione e cerca le città a mano.
class ServizioZona {
  ServizioZona(
    this._posizione,
    this._geocodifica, {
    this.paesiRicerca = CostantiProfilo.paesiRicercaManuale,
    this.attesaPosizione = CostantiProfilo.attesaPosizione,
  });

  final ServizioPosizione _posizione;
  final ServizioGeocodifica _geocodifica;

  /// Paesi ammessi nella ricerca a mano (LIMITE TEMPORANEO: `['IT']`).
  final List<String> paesiRicerca;

  final Duration attesaPosizione;

  /// "Usa la mia posizione" / "Aggiorna dalla posizione" (§3.2, §4).
  ///
  /// Passi: servizi accesi? → permesso (chiesto solo se serve) → UNA lettura
  /// a precisione bassa entro 15 s → arrotondamento → geocodifica inversa del
  /// centro della cella 6. Lancia solo [EccezioneProfilo]:
  /// `localizzazioneSpenta`, `permessoPosizioneNegato`,
  /// `permessoPosizioneNegatoPerSempre`, `posizioneNonTrovata`,
  /// `cittaNonRiconosciuta`, `nessunaRete`, `sconosciuto`.
  Future<Zona> zonaDallaPosizione() async {
    final Arrotondamento arrotondato;
    try {
      if (!await _posizione.serviziAttivi()) {
        throw const EccezioneProfilo(ErroreProfilo.localizzazioneSpenta);
      }
      var permesso = await _posizione.statoPermesso();
      if (permesso == PermessoPosizione.daChiedere) {
        permesso = await _posizione.richiediPermesso();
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
      arrotondato = arrotonda(
        await _posizione.leggiUnaVolta(attesa: attesaPosizione),
      );
    } on EccezioneProfilo {
      rethrow;
    } on TimeoutException {
      throw const EccezioneProfilo(ErroreProfilo.posizioneNonTrovata);
    } catch (e) {
      // Mai le coordinate nel log: solo il tipo dell'errore.
      developer.log('zonaDallaPosizione: ${e.runtimeType}', name: 'popi.zona');
      throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
    }

    final luogo = await _geocodifica.inversa(arrotondato.centroCella6);
    final zona = _zonaDa(
      luogo,
      geohash: arrotondato.geohash5,
      origine: OrigineZona.posizione,
    );
    if (zona == null) {
      throw const EccezioneProfilo(ErroreProfilo.cittaNonRiconosciuta);
    }
    return zona;
  }

  /// Ricerca della città a mano (§3.3, §4.4): al massimo 5 risultati, SOLO
  /// nei paesi di [paesiRicerca], senza doppioni. Il geohash è quello del
  /// punto del comune restituito dal geocoder.
  /// Lista vuota se il testo è troppo corto o non c'è nessun risultato.
  /// Lancia solo [EccezioneProfilo] (`nessunaRete`, `sconosciuto`).
  Future<List<Zona>> cercaCitta(String testo) async {
    final pulito = testo.trim();
    if (lunghezza(pulito) < CostantiProfilo.ricercaCaratteriMinimi) {
      return const [];
    }
    final luoghi = await _geocodifica.diretta(pulito);
    final risultati = <Zona>[];
    final visti = <String>{};
    for (final luogo in luoghi) {
      final punto = luogo.punto;
      if (punto == null) continue;
      final Zona? zona;
      try {
        zona = _zonaDa(
          luogo,
          geohash: codificaGeohash(punto, CostantiProfilo.precisioneGeohash),
          origine: OrigineZona.manuale,
        );
      } on ArgumentError {
        continue; // coordinate fuori intervallo: risultato scartato
      }
      if (zona == null || !paesiRicerca.contains(zona.paese)) continue;
      final chiave = '${zona.citta}|${zona.provincia}|${zona.paese}';
      if (!visti.add(chiave)) continue;
      risultati.add(zona);
      if (risultati.length == CostantiProfilo.ricercaRisultatiMassimi) break;
    }
    return risultati;
  }

  /// Costruisce una zona valida da un luogo, oppure `null` se mancano città
  /// o paese. Città e quartiere oltre 60 caratteri vengono accorciati; con
  /// origine manuale il quartiere non si usa (§3.3).
  Zona? _zonaDa(
    LuogoGeocodificato? luogo, {
    required String geohash,
    required OrigineZona origine,
  }) {
    if (luogo == null) return null;
    final citta = _accorcia(luogo.citta, CostantiProfilo.cittaMassimo);
    final paese = luogo.paese?.trim().toUpperCase();
    if (citta == null || paese == null || !paeseValido(paese)) return null;
    return Zona(
      citta: citta,
      quartiere: origine == OrigineZona.posizione
          ? _accorcia(luogo.quartiere, CostantiProfilo.quartiereMassimo)
          : null,
      provincia: luogo.provincia,
      paese: paese,
      geohash: geohash,
      origine: origine,
    );
  }

  // BUG-010: i caratteri di controllo, di direzione e invisibili (che le
  // regole rifiutano) si tolgono anche dai nomi restituiti dal geocoder.
  static String? _accorcia(String? testo, int massimo) {
    final t = testo == null ? null : togliCaratteriVietati(testo).trim();
    if (t == null || t.isEmpty) return null;
    final rune = t.runes;
    return rune.length <= massimo
        ? t
        : String.fromCharCodes(rune.take(massimo)).trim();
  }
}
