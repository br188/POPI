import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/errore_accesso.dart';
import '../models/stato_accesso.dart';
import 'flusso_stato_accesso.dart';
import 'ricontrollo_verifica_provider.dart';
import 'servizi_provider.dart';

/// Flusso degli stati di accesso S0–S5 (vedi [flussoStatoAccesso]).
///
/// Per "Riprova" nella schermata Avvio: `ref.invalidate(flussoStatoAccessoProvider)`.
final flussoStatoAccessoProvider = StreamProvider<StatoAccesso>((ref) {
  final servizio = ref.watch(servizioAccessoProvider);
  final repository = ref.watch(repositoryUtentiProvider);
  final profili = ref.watch(repositoryProfiliProvider);
  return flussoStatoAccesso(
    utenti: servizio.cambiamentiUtente(),
    documento: repository.osservaDocumento,
    profilo: profili.osservaProfilo,
  );
});

/// Stato di accesso corrente, sempre disponibile (mai "in caricamento"
/// come AsyncValue: il caricamento è la fase S0).
///
/// Uso nelle schermate: `final stato = ref.watch(statoAccessoProvider);`
/// poi `stato.fase`, `stato.email`, `stato.errore`.
/// Nei test si può sostituire direttamente:
/// `statoAccessoProvider.overrideWithValue(StatoAccesso(fase: FaseAccesso.ospite))`.
final statoAccessoProvider = Provider<StatoAccesso>((ref) {
  // Tiene attivo il ricontrollo della verifica email alla ripresa (P0.15-O3).
  ref.watch(ricontrolloVerificaProvider);
  final asincrono = ref.watch(flussoStatoAccessoProvider);
  return switch (asincrono) {
    AsyncData(:final value) => value,
    AsyncError(:final error) => StatoAccesso.caricamento(
      errore: error is EccezioneAccesso
          ? error.errore
          : ErroreAccesso.sconosciuto,
    ),
    _ => const StatoAccesso.caricamento(),
  };
});
