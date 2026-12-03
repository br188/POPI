import 'dart:developer' as developer;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;

import 'elenco_comuni.dart';

/// Percorso dell'elenco dei comuni incluso nell'app (citta-ricerca.md §5).
const String percorsoElencoComuni = 'assets/comuni/comuni_it.json';

/// Fonte dell'elenco dei comuni.
///
/// Interfaccia astratta: l'app usa [AssetRepositoryComuni], i test
/// `RepositoryComuniFinto` (override di `repositoryComuniProvider`).
abstract interface class RepositoryComuni {
  /// Carica l'elenco (una volta: chi lo usa lo tiene in memoria tramite
  /// `elencoComuniProvider`). Lancia [FormatException] se il file è rotto.
  Future<ElencoComuni> carica();
}

/// Legge `assets/comuni/comuni_it.json` e lo decodifica in un isolate
/// (~620 KB: non deve bloccare l'interfaccia). Nessuna rete.
class AssetRepositoryComuni implements RepositoryComuni {
  const AssetRepositoryComuni();

  @override
  Future<ElencoComuni> carica() async {
    try {
      final testo = await rootBundle.loadString(percorsoElencoComuni);
      return await compute(ElencoComuni.daJson, testo);
    } catch (e) {
      // Nel log solo il tipo: il file non contiene dati personali, ma la
      // regola è la stessa per tutti i servizi.
      developer.log('caricaComuni: ${e.runtimeType}', name: 'popi.citta');
      rethrow;
    }
  }
}
