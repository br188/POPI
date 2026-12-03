// Elenco dei comuni in memoria (citta-ricerca.md §5.3): ricerca per nome e
// comune più vicino a un punto. Codice puro Dart: si prova con un elenco
// piccolo costruito nei test, senza asset né Flutter.

import 'dart:convert';

import '../core/geo/geohash.dart';
import '../core/geo/vicinanza.dart';
import '../models/comune.dart';

/// Normalizza un testo per il confronto (§5.3): minuscole, senza accenti,
/// e ogni carattere che non è una lettera o una cifra diventa uno spazio.
/// "Sant'Agata" → "sant agata"; "Forlì" → "forli".
String normalizzaNomeComune(String testo) {
  final minuscolo = testo.toLowerCase();
  final b = StringBuffer();
  for (final r in minuscolo.runes) {
    final c = String.fromCharCode(r);
    final senzaAccento = _senzaAccenti[c] ?? c;
    if (RegExp(r'^[a-z0-9]+$').hasMatch(senzaAccento)) {
      b.write(senzaAccento);
    } else {
      b.write(' ');
    }
  }
  return b.toString().trim().replaceAll(RegExp(r' +'), ' ');
}

/// Lettere accentate presenti nei nomi dei comuni italiani (anche quelli
/// bilingui in tedesco, francese e sloveno) e la loro forma senza accento.
const Map<String, String> _senzaAccenti = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'č': 'c', 'ć': 'c', 'š': 's', 'ž': 'z', 'ñ': 'n', 'ß': 'ss',
};

/// Una voce dell'elenco già preparata per la ricerca.
class _VoceRicerca {
  _VoceRicerca(this.comune)
    : parole = normalizzaNomeComune(comune.nome).split(' '),
      forme = {
        normalizzaNomeComune(comune.nome),
        for (final parte in comune.nome.split('/')) normalizzaNomeComune(parte),
      };

  final Comune comune;

  /// Il nome normalizzato intero e, per i bilingui, ciascuna delle due forme
  /// ("bolzano bozen", "bolzano", "bozen").
  final Set<String> forme;

  /// Parole del nome normalizzato ("sesto", "san", "giovanni").
  final List<String> parole;

  /// 0 = il nome inizia con [testo]; 1 = una parola successiva inizia con
  /// [testo]; `null` = nessuna corrispondenza. [testo] è già "compatto"
  /// (senza spazi): "sant agata" e "santagata" si cercano allo stesso modo.
  int? corrispondenza(String testo) {
    for (var i = 0; i < parole.length; i++) {
      if (parole.sublist(i).join().startsWith(testo)) return i == 0 ? 0 : 1;
    }
    return null;
  }
}

/// L'elenco completo dei comuni, caricato una volta e tenuto in memoria.
class ElencoComuni {
  ElencoComuni(Iterable<Comune> comuni)
    : _voci = [for (final c in comuni) _VoceRicerca(c)],
      _perCodice = {for (final c in comuni) c.codice: c} {
    for (final v in _voci) {
      final chiave = v.parole.join(' ');
      _omonimi[chiave] = (_omonimi[chiave] ?? 0) + 1;
    }
  }

  /// Crea l'elenco dal testo JSON dell'asset (lista di voci `c`, `n`, `p`,
  /// `lat`, `lng`, `ab`). Lancia [FormatException] se il file non è valido.
  /// È una funzione di primo livello: si può eseguire in un isolate con
  /// `compute(ElencoComuni.daJson, testo)`.
  static ElencoComuni daJson(String testo) {
    final dati = jsonDecode(testo);
    if (dati is! List) throw const FormatException('Elenco non valido');
    return ElencoComuni([
      for (final voce in dati) Comune.daVoce(voce as Map<String, dynamic>),
    ]);
  }

  /// Caratteri minimi per cercare (§3.2: dopo 2 caratteri).
  static const int caratteriMinimi = 2;

  /// Suggerimenti massimi (§3.2).
  static const int suggerimentiMassimi = 8;

  final List<_VoceRicerca> _voci;
  final Map<String, Comune> _perCodice;
  final Map<String, int> _omonimi = {};

  /// Numero di comuni nell'elenco.
  int get lunghezza => _voci.length;

  /// Il comune con [codice], oppure `null` se non c'è (es. soppresso).
  Comune? perCodice(String codice) => _perCodice[codice];

  /// `true` se esiste un altro comune con lo stesso nome (la barra mostra la
  /// sigla della provincia solo in questo caso, §3.1).
  bool haOmonimi(Comune comune) =>
      (_omonimi[normalizzaNomeComune(comune.nome)] ?? 0) > 1;

  /// Ricerca di §5.3: al massimo [massimo] comuni, prima quelli il cui nome
  /// INIZIA con [testo], poi quelli con una parola che inizia con [testo];
  /// a parità più abitanti prima, poi nome e codice (ordine stabile).
  /// Lista vuota se [testo] ha meno di 2 caratteri utili.
  List<Comune> cerca(String testo, {int massimo = suggerimentiMassimi}) {
    final compatto = normalizzaNomeComune(testo).replaceAll(' ', '');
    if (compatto.runes.length < caratteriMinimi) return const [];
    final trovati = <(int, _VoceRicerca)>[];
    for (final v in _voci) {
      final c = v.corrispondenza(compatto);
      if (c != null) trovati.add((c, v));
    }
    trovati.sort((a, b) {
      final x = a.$1.compareTo(b.$1);
      if (x != 0) return x;
      final y = b.$2.comune.abitanti.compareTo(a.$2.comune.abitanti);
      if (y != 0) return y;
      final z = a.$2.comune.nome.compareTo(b.$2.comune.nome);
      return z != 0 ? z : a.$2.comune.codice.compareTo(b.$2.comune.codice);
    });
    return [for (final t in trovati.take(massimo)) t.$2.comune];
  }

  /// Il comune il cui centro è più vicino a [punto] (haversine, §4.2), con
  /// la distanza in km (uso interno: MAI mostrarla). `null` se l'elenco è
  /// vuoto.
  ({Comune comune, double km})? piuVicino(Punto punto) {
    Comune? migliore;
    var minima = double.infinity;
    for (final v in _voci) {
      final d = distanzaHaversineKm(punto, v.comune.punto);
      if (d < minima) {
        minima = d;
        migliore = v.comune;
      }
    }
    return migliore == null ? null : (comune: migliore, km: minima);
  }

  /// Il comune che si chiama esattamente [nome] (confronto normalizzato) più
  /// vicino a [vicinoA], oppure `null`. Serve quando si toglie la zona di
  /// casa: il luogo attivo diventa il comune della zona tolta (§8).
  Comune? perNome(String nome, {required Punto vicinoA}) {
    final cercato = normalizzaNomeComune(nome);
    Comune? migliore;
    var minima = double.infinity;
    for (final v in _voci) {
      if (!v.forme.contains(cercato)) continue;
      final d = distanzaHaversineKm(vicinoA, v.comune.punto);
      if (d < minima) {
        minima = d;
        migliore = v.comune;
      }
    }
    return migliore;
  }
}
