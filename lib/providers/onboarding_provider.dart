// Onboarding in 4 passi (profilo.md §3.1–3.6, citta-ricerca.md §3.6): bozza in memoria e
// "Completa il profilo".

import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/bozza_profilo.dart';
import '../models/errore_profilo.dart';
import '../models/zona.dart';
import 'operazione_profilo.dart';
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

/// Metodi comuni per modificare una [BozzaProfilo] (onboarding e Modifica).
mixin MetodiBozza {
  BozzaProfilo get bozzaCorrente;
  void sostituisciBozza(BozzaProfilo bozza);

  void impostaNome(String nome) =>
      sostituisciBozza(bozzaCorrente.copia(nome: nome));

  /// Foto già elaborata (da `sceltaFotoProvider`).
  void impostaFoto(Uint8List foto) => sostituisciBozza(
      bozzaCorrente.copia(fotoNuova: foto, rimuoviFoto: false));

  /// "Rimuovi foto": toglie la foto scelta e, in Modifica, segna la
  /// rimozione di quella salvata.
  void rimuoviFoto() => sostituisciBozza(
      bozzaCorrente.copia(togliFotoNuova: true, rimuoviFoto: true));

  /// Zona confermata (dalla posizione o dalla ricerca). Con una zona dalla
  /// posizione l'interruttore del quartiere torna acceso (predefinito, §3.2).
  void impostaZona(Zona zona) => sostituisciBozza(bozzaCorrente.copia(
        zona: zona,
        mostraQuartiere: zona.quartiere != null,
      ));

  /// Interruttore "Mostra il mio quartiere".
  void impostaMostraQuartiere(bool mostra) =>
      sostituisciBozza(bozzaCorrente.copia(mostraQuartiere: mostra));

  /// Tocco su un'etichetta di interesse. Restituisce `false` se è
  /// l'undicesimo: mostrare "Puoi scegliere al massimo 10 interessi."
  bool alternaInteresse(String codice) {
    final nuova = bozzaCorrente.alternaInteresse(codice);
    if (nuova == null) return false;
    sostituisciBozza(nuova);
    return true;
  }

  /// Numero di figli (0–10) oppure `null` = "Preferisco non dirlo".
  void impostaFigliNumero(int? numero) => sostituisciBozza(numero == null
      ? bozzaCorrente.copia(togliFigliNumero: true)
      : bozzaCorrente.copia(figliNumero: numero));

  void alternaFascia(String codice) =>
      sostituisciBozza(bozzaCorrente.alternaFascia(codice));

  /// "Salta" del passo figli.
  void saltaFigli() => sostituisciBozza(bozzaCorrente.saltaFigli());

  void impostaPresentazione(String testo) =>
      sostituisciBozza(bozzaCorrente.copia(presentazione: testo));

  /// Interruttore "Mostra il mio profilo agli altri papà" (Modifica).
  void impostaVisibile(bool visibile) =>
      sostituisciBozza(bozzaCorrente.copia(visibile: visibile));
}

/// Bozza dell'onboarding, SOLO in memoria (§3): si perde chiudendo l'app o
/// la schermata (provider `autoDispose`).
///
/// Uso: `ref.watch(bozzaOnboardingProvider)` per leggere (es.
/// `bozza.erroreNome == null` abilita "Avanti" del passo 1) e
/// `ref.read(bozzaOnboardingProvider.notifier).impostaNome(testo)` per cambiare.
class BozzaOnboardingNotifier extends Notifier<BozzaProfilo> with MetodiBozza {
  @override
  BozzaProfilo build() => const BozzaProfilo();

  @override
  BozzaProfilo get bozzaCorrente => state;

  @override
  void sostituisciBozza(BozzaProfilo bozza) => state = bozza;

  /// Ricomincia dal passo 1 con la bozza vuota.
  void svuota() => state = const BozzaProfilo();
}

final bozzaOnboardingProvider =
    NotifierProvider.autoDispose<BozzaOnboardingNotifier, BozzaProfilo>(
  BozzaOnboardingNotifier.new,
);

/// "Completa il profilo" (§3.6).
///
/// Uso: `await ref.read(completamentoProfiloProvider.notifier).completa()`.
/// - riuscito: lo stato passa a S5 e il router porta da solo a Home;
/// - errore `caricamentoFotoFallito`: mostrare "Riprova" (`completa()`) e
///   "Continua senza foto" (`completa(senzaFoto: true)`);
/// - altri errori: `nessunaRete`, `sconosciuto` (la bozza resta in memoria).
/// Una foto già caricata viene riusata al nuovo tentativo.
class CompletamentoProfiloNotifier extends OperazioneProfiloNotifier {
  /// L'ultima foto caricata con successo (stessa istanza = già su Storage).
  Uint8List? _fotoCaricata;

  Future<bool> completa({bool senzaFoto = false}) async {
    final bozza = ref.read(bozzaOnboardingProvider);
    final dati = bozza.dati();
    final uid = ref.read(statoAccessoProvider).uid;
    if (dati == null) return false; // l'interfaccia non dovrebbe permetterlo
    final repository = ref.read(repositoryProfiliProvider);
    return esegui('completaProfilo', () async {
      if (uid == null) throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
      var conFoto = false;
      final foto = senzaFoto ? null : bozza.fotoNuova;
      if (foto != null) {
        if (!identical(foto, _fotoCaricata)) {
          try {
            await repository.caricaFoto(uid, foto);
          } on EccezioneProfilo {
            throw const EccezioneProfilo(ErroreProfilo.caricamentoFotoFallito);
          }
          _fotoCaricata = foto;
        }
        conFoto = true;
      } else if (_fotoCaricata != null) {
        // "Continua senza foto" dopo un caricamento riuscito: togliamo il
        // file rimasto su Storage (se non riesce, lo registriamo e basta).
        try {
          await repository.eliminaFoto(uid);
          _fotoCaricata = null;
        } on EccezioneProfilo catch (e) {
          developer.log('foto non rimossa: ${e.errore.name}',
              name: 'popi.profilo');
        }
      }
      // P5.0: il profilo nasce senza zona di casa (citta-ricerca.md §3.6).
      await repository.creaProfilo(uid, dati, conFoto: conFoto);
    });
  }
}

final completamentoProfiloProvider = NotifierProvider.autoDispose<
    CompletamentoProfiloNotifier, StatoOperazioneProfilo>(
  CompletamentoProfiloNotifier.new,
);
