// Validatori del profilo (profilo.md §5.1–5.5, §6).
//
// Funzioni pure come quelle di `validatori_accesso.dart`: restituiscono `null`
// se il valore va bene, altrimenti un [ErroreCampoProfilo].
// Le regole Firestore fanno gli stessi controlli (stessi limiti e stesse
// espressioni regolari): se cambi qualcosa qui, cambialo anche in
// `firestore.rules`.
//
// Le lunghezze si contano in caratteri Unicode (`runes.length`), come
// `size()` nelle regole: "Nicolò" ha 6 caratteri, anche se "ò" occupa 2 byte.

import '../../models/costanti_profilo.dart';
import '../../models/errore_campo_profilo.dart';
import '../../models/zona.dart';
import '../geo/geohash.dart';
import 'testo_sicuro.dart';

/// Almeno una lettera di qualsiasi alfabeto (`\p{L}`: anche à, ñ, ł...).
final RegExp _unaLettera = RegExp(r'\p{L}', unicode: true);

/// Spazi di qualsiasi tipo (anche a capo e tabulazioni).
final RegExp _spazi = RegExp(r'\s+', unicode: true);

/// Codice paese ISO 3166-1 alfa-2: due lettere maiuscole.
final RegExp _formatoPaese = RegExp(r'^[A-Z]{2}$');

/// Lunghezza in caratteri Unicode.
int lunghezza(String testo) => testo.runes.length;

/// `true` se [testo] contiene email, link o numeri di telefono, anche
/// camuffati (§5.1, §7.8, BUG-010): vedi `contieneContattoOCamuffato` in
/// `testo_sicuro.dart`. Nelle regole: funzione `contenutoVietato`.
bool contieneContenutoVietato(String testo) =>
    contieneContattoOCamuffato(testo);

/// Pulisce il nome: toglie caratteri di controllo, di direzione e invisibili
/// (BUG-010) e spazi iniziali/finali, riduce gli spazi multipli (anche a
/// capo) a uno solo.
/// Esempio: `"  Gian   Luca  "` → `"Gian Luca"` (CP2).
String pulisciNome(String nome) => togliCaratteriVietati(nome
        .replaceAll('\t', ' ')
        .replaceAll('\r', ' '))
    .replaceAll(_spazi, ' ')
    .trim();

/// Pulisce la presentazione: toglie i caratteri di controllo, di direzione e
/// invisibili (l'a capo resta, BUG-010) e gli spazi iniziali e finali.
String pulisciPresentazione(String testo) =>
    togliCaratteriVietati(testo).trim();

/// Valida il nome visualizzato (dopo [pulisciNome]).
ErroreCampoProfilo? validaNome(String? nome) {
  final pulito = pulisciNome(nome ?? '');
  final n = lunghezza(pulito);
  if (n < CostantiProfilo.nomeMinimo) return ErroreCampoProfilo.nomeTroppoCorto;
  if (n > CostantiProfilo.nomeMassimo) return ErroreCampoProfilo.nomeTroppoLungo;
  // BUG-010: nel nome niente `<` e `>` (HTML).
  if (!_unaLettera.hasMatch(pulito) ||
      contieneContenutoVietato(pulito) ||
      pulito.contains(RegExp('[<>]'))) {
    return ErroreCampoProfilo.nomeNonAmmesso;
  }
  return null;
}

/// Valida la presentazione (facoltativa, dopo [pulisciPresentazione]).
ErroreCampoProfilo? validaPresentazione(String? testo) {
  final pulito = pulisciPresentazione(testo ?? '');
  if (lunghezza(pulito) > CostantiProfilo.presentazioneMassimo) {
    return ErroreCampoProfilo.presentazioneTroppoLunga;
  }
  if (contieneContenutoVietato(pulito) || contieneTagHtml(pulito)) {
    return ErroreCampoProfilo.presentazioneNonAmmessa;
  }
  return null;
}

/// Valida gli interessi: 1–10 codici della lista chiusa, senza ripetizioni.
ErroreCampoProfilo? validaInteressi(List<String> interessi) {
  if (interessi.isEmpty) return ErroreCampoProfilo.interessiNessuno;
  if (interessi.length > CostantiProfilo.interessiMassimo) {
    return ErroreCampoProfilo.interessiTroppi;
  }
  if (interessi.toSet().length != interessi.length ||
      !interessi.every(CostantiProfilo.interessi.contains)) {
    return ErroreCampoProfilo.interessiNonValidi;
  }
  return null;
}

/// Valida il numero di figli: `null` ("Preferisco non dirlo") oppure 0–10.
ErroreCampoProfilo? validaFigliNumero(int? numero) {
  if (numero == null) return null;
  if (numero < CostantiProfilo.figliMinimo ||
      numero > CostantiProfilo.figliMassimo) {
    return ErroreCampoProfilo.figliNonValidi;
  }
  return null;
}

/// Valida le fasce d'età: 0–6 codici della lista, senza ripetizioni.
ErroreCampoProfilo? validaFasce(List<String> fasce) {
  if (fasce.length > CostantiProfilo.fasceFigli.length ||
      fasce.toSet().length != fasce.length ||
      !fasce.every(CostantiProfilo.fasceFigli.contains)) {
    return ErroreCampoProfilo.fasceNonValide;
  }
  return null;
}

/// `true` se [paese] è un codice ISO 3166-1 alfa-2 maiuscolo (es. `IT`).
bool paeseValido(String paese) => _formatoPaese.hasMatch(paese);

/// `true` se [geohash] ha esattamente 5 caratteri dell'alfabeto geohash.
bool geohashValido(String geohash) =>
    formatoGeohash(CostantiProfilo.precisioneGeohash).hasMatch(geohash);

/// Valida una zona: presente, con città 1–60 caratteri, quartiere `null` o
/// 1–60 (senza caratteri vietati, BUG-010), paese ISO e geohash di 5
/// caratteri.
ErroreCampoProfilo? validaZona(Zona? zona) {
  if (zona == null) return ErroreCampoProfilo.zonaNonValida;
  final citta = lunghezza(zona.citta);
  final quartiere = zona.quartiere;
  if (citta < 1 ||
      citta > CostantiProfilo.cittaMassimo ||
      (quartiere != null &&
          (lunghezza(quartiere) < 1 ||
              lunghezza(quartiere) > CostantiProfilo.quartiereMassimo)) ||
      contieneCaratteriVietati(zona.citta) ||
      (quartiere != null && contieneCaratteriVietati(quartiere)) ||
      !paeseValido(zona.paese) ||
      !geohashValido(zona.geohash)) {
    return ErroreCampoProfilo.zonaNonValida;
  }
  return null;
}
