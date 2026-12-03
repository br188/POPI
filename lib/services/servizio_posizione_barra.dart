// "Usa la mia posizione" nella barra della città (citta-ricerca.md §4.2).
//
// Differenza con la zona di casa: qui NON si usa la geocodifica. Il nome del
// luogo è il comune dell'elenco più vicino al centro della cella, calcolato
// sul telefono: niente esce dal telefono.

import 'dart:developer' as developer;

import '../core/geo/geohash.dart';
import '../models/costanti_citta.dart';
import '../models/costanti_profilo.dart';
import '../models/errore_luogo.dart';
import '../models/errore_profilo.dart';
import '../models/luogo_attivo.dart';
import 'elenco_comuni.dart';
import 'servizio_posizione.dart';
import 'servizio_zona.dart' show leggiPosizioneArrotondata;

class ServizioPosizioneBarra {
  ServizioPosizioneBarra(
    this._posizione, {
    required this._elenco,
    this.attesaPosizione = CostantiProfilo.attesaPosizione,
  });

  final ServizioPosizione _posizione;
  final Future<ElencoComuni> Function() _elenco;
  final Duration attesaPosizione;

  /// Una lettura (permesso chiesto solo se serve), arrotondamento immediato
  /// al geohash 5, comune più vicino al centro della cella.
  ///
  /// Restituisce un [LuogoPosizione] che contiene SOLO la cella e il comune:
  /// le coordinate lette sono già state scartate. Lancia solo
  /// [EccezioneLuogo] (vedi [ErroreLuogo]); con [ErroreLuogo.fuoriItalia] il
  /// luogo attivo non deve cambiare.
  Future<LuogoPosizione> luogoDallaPosizione() async {
    final String cella;
    try {
      cella = (await leggiPosizioneArrotondata(
        _posizione,
        attesa: attesaPosizione,
      ))
          .geohash5;
    } on EccezioneProfilo catch (e) {
      throw EccezioneLuogo(switch (e.errore) {
        ErroreProfilo.permessoPosizioneNegato => ErroreLuogo.permessoNegato,
        ErroreProfilo.permessoPosizioneNegatoPerSempre =>
          ErroreLuogo.permessoNegatoPerSempre,
        ErroreProfilo.localizzazioneSpenta => ErroreLuogo.localizzazioneSpenta,
        ErroreProfilo.posizioneNonTrovata => ErroreLuogo.posizioneNonTrovata,
        _ => ErroreLuogo.sconosciuto,
      });
    }

    final ElencoComuni elenco;
    try {
      elenco = await _elenco();
    } catch (e) {
      developer.log('elencoComuni: ${e.runtimeType}', name: 'popi.citta');
      throw const EccezioneLuogo(ErroreLuogo.sconosciuto);
    }
    final vicino = elenco.piuVicino(centroGeohash(cella));
    if (vicino == null || vicino.km > CostantiCitta.distanzaMassimaComuneKm) {
      throw const EccezioneLuogo(ErroreLuogo.fuoriItalia);
    }
    return LuogoPosizione(geohash5: cella, comune: vicino.comune);
  }
}
