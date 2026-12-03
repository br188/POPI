import 'package:shared_preferences/shared_preferences.dart';

/// Preferenze salvate SOLO sul telefono (citta-ricerca.md §4.3): oggi il
/// luogo attivo e i comuni recenti. Nulla di quello che passa di qui va in
/// Firestore o nei log.
///
/// Interfaccia astratta: l'app usa [SharedPreferenzeLocali], i test
/// `PreferenzeLocaliFinte` (in memoria, override di `preferenzeLocaliProvider`).
/// Gli errori del plugin arrivano come eccezioni normali: chi chiama li
/// registra e prosegue (una preferenza persa non è un errore bloccante).
abstract interface class PreferenzeLocali {
  Future<String?> leggiTesto(String chiave);
  Future<void> scriviTesto(String chiave, String valore);
  Future<List<String>?> leggiLista(String chiave);
  Future<void> scriviLista(String chiave, List<String> valore);
  Future<void> rimuovi(String chiave);
}

/// Implementazione con `SharedPreferencesAsync` (nessuna cache condivisa:
/// ogni lettura va al disco, va bene per pochi valori letti all'avvio).
class SharedPreferenzeLocali implements PreferenzeLocali {
  SharedPreferenzeLocali([SharedPreferencesAsync? preferenze])
    : _iniettate = preferenze;

  final SharedPreferencesAsync? _iniettate;
  SharedPreferencesAsync? _creata;

  /// Creata al primo uso: il costruttore del plugin può fallire (es. nei
  /// test senza piattaforma) e l'errore deve arrivare a chi chiama, dentro
  /// il suo `try`, non alla creazione del provider.
  SharedPreferencesAsync get _p =>
      _iniettate ?? (_creata ??= SharedPreferencesAsync());

  @override
  Future<String?> leggiTesto(String chiave) => _p.getString(chiave);

  @override
  Future<void> scriviTesto(String chiave, String valore) =>
      _p.setString(chiave, valore);

  @override
  Future<List<String>?> leggiLista(String chiave) => _p.getStringList(chiave);

  @override
  Future<void> scriviLista(String chiave, List<String> valore) =>
      _p.setStringList(chiave, valore);

  @override
  Future<void> rimuovi(String chiave) => _p.remove(chiave);
}
