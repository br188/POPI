// Finti della barra della città (P5.0): elenco dei comuni piccolo e
// preferenze in memoria.
//
// Uso:
//   ProviderScope(overrides: [
//     repositoryComuniProvider.overrideWithValue(RepositoryComuniFinto()),
//     preferenzeLocaliProvider.overrideWithValue(PreferenzeLocaliFinte()),
//   ])
// Il tester e il designer possono importarli da `test/providers/finti_citta.dart`.

import 'dart:async';

import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/comune.dart';
import 'package:popi/services/elenco_comuni.dart';
import 'package:popi/services/preferenze_locali.dart';
import 'package:popi/services/repository_comuni.dart';

Comune _c(String codice, String nome, String p, double lat, double lng,
        int ab) =>
    Comune(
      codice: codice,
      nome: nome,
      provincia: p,
      punto: Punto(lat, lng),
      abitanti: ab,
    );

/// Comuni di prova (centri e abitanti come nell'elenco vero, arrotondati).
/// Contiene i comuni del prototipo, due omonimi "Calliano" e i casi della
/// ricerca di citta-ricerca.md §11 (rom, forli, sant agata, giovanni).
final List<Comune> comuniDiProva = [
  _c('015146', 'Milano', 'MI', 45.4666, 9.1906, 1242123),
  _c('108033', 'Monza', 'MB', 45.5836, 9.2736, 119856),
  _c('015209', 'Sesto San Giovanni', 'MI', 45.5323, 9.2302, 76514),
  _c('058091', 'Roma', 'RM', 41.893, 12.4835, 2617175),
  _c('016189', 'Romano di Lombardia', 'BG', 45.5194, 9.7547, 19189),
  _c('001272', 'Torino', 'TO', 45.0733, 7.6807, 872367),
  _c('037006', 'Bologna', 'BO', 44.4938, 11.3426, 371337),
  _c('063049', 'Napoli', 'NA', 40.8518, 14.2681, 962003),
  _c('022035', 'Calliano', 'TN', 45.933, 11.095, 1611),
  // Nell'elenco vero si chiama "Calliano Monferrato" dal 2023: qui resta
  // "Calliano" per provare gli omonimi (CR4).
  _c('005014', 'Calliano', 'AT', 45.0062, 8.2573, 1392),
  _c('040012', 'Forlì', 'FC', 44.2218, 12.0414, 116434),
  _c('062070', "Sant'Agata de' Goti", 'BN', 41.0893, 14.4972, 11372),
  _c('083084', "Sant'Agata di Militello", 'ME', 38.0683, 14.6339, 13079),
  _c('021008', 'Bolzano/Bozen', 'BZ', 46.4907, 11.3398, 102575),
];

/// Repository dei comuni finto: elenco [comuni] (predefinito
/// [comuniDiProva]), errore programmabile, contatore dei caricamenti.
class RepositoryComuniFinto implements RepositoryComuni {
  RepositoryComuniFinto({List<Comune>? comuni, this.errore})
    : comuni = comuni ?? comuniDiProva;

  final List<Comune> comuni;

  /// Se non è `null`, `carica()` lancia questo errore.
  Object? errore;

  /// Se impostato, `carica()` attende questo completer.
  Completer<void>? attesa;

  int caricamenti = 0;

  @override
  Future<ElencoComuni> carica() async {
    caricamenti++;
    if (attesa != null) await attesa!.future;
    final e = errore;
    if (e != null) throw e;
    return ElencoComuni(comuni);
  }
}

/// Preferenze in memoria, con registro delle scritture ed errore
/// programmabile (per provare che un errore non blocca la barra).
class PreferenzeLocaliFinte implements PreferenzeLocali {
  final Map<String, Object> valori = {};

  /// Chiavi scritte o rimosse, in ordine (es. `scrivi:luogoAttivo_A`).
  final List<String> registro = [];

  /// Se `true`, ogni operazione lancia un errore.
  bool rotte = false;

  void _controlla() {
    if (rotte) throw StateError('preferenze finte rotte');
  }

  @override
  Future<String?> leggiTesto(String chiave) async {
    _controlla();
    final v = valori[chiave];
    return v is String ? v : null;
  }

  @override
  Future<void> scriviTesto(String chiave, String valore) async {
    _controlla();
    registro.add('scrivi:$chiave');
    valori[chiave] = valore;
  }

  @override
  Future<List<String>?> leggiLista(String chiave) async {
    _controlla();
    final v = valori[chiave];
    return v is List<String> ? List.of(v) : null;
  }

  @override
  Future<void> scriviLista(String chiave, List<String> valore) async {
    _controlla();
    registro.add('scrivi:$chiave');
    valori[chiave] = List<String>.of(valore);
  }

  @override
  Future<void> rimuovi(String chiave) async {
    _controlla();
    registro.add('rimuovi:$chiave');
    valori.remove(chiave);
  }
}
