import 'dart:typed_data';

import '../core/validazione/validatori_profilo.dart';
import 'costanti_profilo.dart';
import 'errore_campo_profilo.dart';
import 'profilo.dart';
import 'zona.dart';

/// I valori del profilo GIÀ PULITI e VALIDATI, pronti per la scrittura.
///
/// Li produce [BozzaProfilo.dati]; il repository li trasforma nella mappa
/// di Firestore aggiungendo date e campi di stato.
///
/// P5.0 (citta-ricerca.md §3.6–§3.7): la zona di casa NON fa parte dei dati
/// del profilo: si imposta e si toglie dalla schermata Zona di casa
/// (`zonaCasaProvider`). Il profilo si crea sempre senza zona.
class DatiProfilo {
  const DatiProfilo({
    required this.nomeVisualizzato,
    required this.presentazione,
    required this.interessi,
    required this.figliNumero,
    required this.figliFasce,
    required this.visibile,
  });

  final String nomeVisualizzato;
  final String presentazione;
  final List<String> interessi;
  final int? figliNumero;
  final List<String> figliFasce;
  final bool visibile;

  @override
  String toString() => 'DatiProfilo($nomeVisualizzato)';
}

/// Bozza del profilo in memoria: usata dall'onboarding (passi 1–4) e dalla
/// Modifica profilo. Immutabile: ogni modifica crea una nuova bozza
/// (metodo [copia]). Nulla viene salvato finché non si chiama "Completa" o
/// "Salva".
class BozzaProfilo {
  const BozzaProfilo({
    this.nome = '',
    this.fotoNuova,
    this.rimuoviFoto = false,
    this.zona,
    this.mostraQuartiere = true,
    this.interessi = const [],
    this.figliNumero,
    this.figliFasce = const [],
    this.presentazione = '',
    this.visibile = true,
  });

  /// Bozza iniziale della Modifica profilo, a partire dal profilo salvato.
  ///
  /// [cittaManuale] è il campo privato `utenti/{uid}.cittaManuale`.
  factory BozzaProfilo.daProfilo(Profilo profilo, {required bool cittaManuale}) {
    final citta = profilo.cittaCasa;
    final paese = profilo.paese;
    final geohash = profilo.geohash;
    return BozzaProfilo(
      nome: profilo.nomeVisualizzato,
      zona: citta == null || paese == null || geohash == null
          ? null
          : Zona(
              citta: citta,
              quartiere: profilo.quartiere,
              paese: paese,
              geohash: geohash,
              origine:
                  cittaManuale ? OrigineZona.manuale : OrigineZona.posizione,
            ),
      mostraQuartiere: profilo.quartiere != null,
      interessi: profilo.interessi,
      figliNumero: profilo.figliNumero,
      figliFasce: profilo.figliFasce,
      presentazione: profilo.presentazione,
      visibile: profilo.visibile,
    );
  }

  /// Nome come digitato (si pulisce al salvataggio con `pulisciNome`).
  final String nome;

  /// Foto GIÀ ELABORATA (JPEG 512 px senza EXIF) da caricare, oppure `null`.
  final Uint8List? fotoNuova;

  /// Solo in Modifica: `true` se il papà ha toccato "Rimuovi foto".
  final bool rimuoviFoto;

  /// Zona di casa attuale (solo da mostrare), oppure `null`.
  ///
  /// P5.0: NON si salva con il profilo ([dati] la ignora). Resta per le
  /// schermate di M1 finché il designer non le aggiorna (P5.0c); la zona si
  /// imposta con `zonaCasaProvider`.
  final Zona? zona;

  /// Interruttore "Mostra il mio quartiere" (come [zona]: non si salva qui).
  final bool mostraQuartiere;

  final List<String> interessi;

  /// `null` = "Preferisco non dirlo".
  final int? figliNumero;

  final List<String> figliFasce;
  final String presentazione;

  /// Interruttore "Mostra il mio profilo agli altri papà".
  final bool visibile;

  /// Quartiere che verrà salvato: solo se la zona viene dalla posizione,
  /// il quartiere esiste e l'interruttore è acceso (§3.2, §3.3).
  String? get quartiereDaSalvare {
    final z = zona;
    if (z == null || z.manuale || !mostraQuartiere) return null;
    return z.quartiere;
  }

  /// `true` se l'interruttore del quartiere ha senso (zona dalla posizione
  /// con quartiere disponibile).
  bool get quartiereDisponibile {
    final z = zona;
    return z != null && !z.manuale && z.quartiere != null;
  }

  // ---------- Validità dei passi dell'onboarding ----------

  /// Passo 1: nome valido (la foto è facoltativa).
  ErroreCampoProfilo? get erroreNome => validaNome(nome);

  /// Zona valida (solo per le schermate di M1: non conta più per [valida]).
  ErroreCampoProfilo? get erroreZona => validaZona(zona);

  /// Passo 2: 1–10 interessi.
  ErroreCampoProfilo? get erroreInteressi => validaInteressi(interessi);

  /// Passo 3: figli (facoltativi).
  ErroreCampoProfilo? get erroreFigli =>
      validaFigliNumero(figliNumero) ?? validaFasce(figliFasce);

  /// Passo 4: presentazione (facoltativa).
  ErroreCampoProfilo? get errorePresentazione =>
      validaPresentazione(presentazione);

  /// Primo errore della bozza, oppure `null` se tutto è valido. La zona non
  /// conta (P5.0: è facoltativa e fuori dall'onboarding).
  ErroreCampoProfilo? get primoErrore =>
      erroreNome ?? erroreInteressi ?? erroreFigli ?? errorePresentazione;

  bool get valida => primoErrore == null;

  /// Valori puliti pronti per la scrittura, oppure `null` se la bozza non è valida.
  DatiProfilo? dati() {
    if (!valida) return null;
    return DatiProfilo(
      nomeVisualizzato: pulisciNome(nome),
      presentazione: pulisciPresentazione(presentazione),
      interessi: List.unmodifiable(interessi),
      figliNumero: figliNumero,
      figliFasce: List.unmodifiable(figliFasce),
      visibile: visibile,
    );
  }

  /// Crea una copia con i campi indicati cambiati.
  ///
  /// Per i campi che possono diventare `null` (foto, zona, figliNumero) si
  /// usano i parametri `togli...`: ad esempio `copia(togliFigliNumero: true)`.
  BozzaProfilo copia({
    String? nome,
    Uint8List? fotoNuova,
    bool togliFotoNuova = false,
    bool? rimuoviFoto,
    Zona? zona,
    bool? mostraQuartiere,
    List<String>? interessi,
    int? figliNumero,
    bool togliFigliNumero = false,
    List<String>? figliFasce,
    String? presentazione,
    bool? visibile,
  }) {
    return BozzaProfilo(
      nome: nome ?? this.nome,
      fotoNuova: togliFotoNuova ? null : (fotoNuova ?? this.fotoNuova),
      rimuoviFoto: rimuoviFoto ?? this.rimuoviFoto,
      zona: zona ?? this.zona,
      mostraQuartiere: mostraQuartiere ?? this.mostraQuartiere,
      interessi: interessi ?? this.interessi,
      figliNumero:
          togliFigliNumero ? null : (figliNumero ?? this.figliNumero),
      figliFasce: figliFasce ?? this.figliFasce,
      presentazione: presentazione ?? this.presentazione,
      visibile: visibile ?? this.visibile,
    );
  }

  /// Aggiunge o toglie un interesse. Restituisce `null` se l'operazione
  /// non è ammessa (undicesimo interesse o codice fuori lista): in quel caso
  /// l'interfaccia mostra "Puoi scegliere al massimo 10 interessi.".
  BozzaProfilo? alternaInteresse(String codice) {
    if (interessi.contains(codice)) {
      return copia(interessi: [...interessi]..remove(codice));
    }
    if (!CostantiProfilo.interessi.contains(codice) ||
        interessi.length >= CostantiProfilo.interessiMassimo) {
      return null;
    }
    return copia(interessi: [...interessi, codice]);
  }

  /// Aggiunge o toglie una fascia d'età (codici fuori lista ignorati).
  BozzaProfilo alternaFascia(String codice) {
    if (figliFasce.contains(codice)) {
      return copia(figliFasce: [...figliFasce]..remove(codice));
    }
    if (!CostantiProfilo.fasceFigli.contains(codice)) return this;
    return copia(figliFasce: [...figliFasce, codice]);
  }

  /// "Salta" del passo figli: svuota numero e fasce.
  BozzaProfilo saltaFigli() =>
      copia(togliFigliNumero: true, figliFasce: const []);
}
