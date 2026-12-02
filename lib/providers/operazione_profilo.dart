import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/errore_profilo.dart';

/// Esegue un'operazione del profilo con le regole comuni (come M0):
/// - se è già in corso, una seconda chiamata è ignorata (doppio tocco);
/// - gli errori finiscono solo nello stato come [ErroreProfilo], mai come
///   eccezioni verso la schermata;
/// - un errore inatteso viene registrato nel log e diventa `sconosciuto`.
///
/// [leggi] e [scrivi] accedono allo stato dell'operazione del notifier.
Future<bool> eseguiOperazioneProfilo({
  required String nome,
  required Ref ref,
  required StatoOperazioneProfilo Function() leggi,
  required void Function(StatoOperazioneProfilo) scrivi,
  required Future<void> Function() operazione,
}) async {
  if (leggi().inCorso) return false; // secondo tocco: ignorato
  scrivi(const StatoOperazioneProfilo(inCorso: true));
  try {
    await operazione();
    if (ref.mounted) scrivi(const StatoOperazioneProfilo(riuscita: true));
    return true;
  } on EccezioneProfilo catch (e) {
    if (ref.mounted) scrivi(StatoOperazioneProfilo(errore: e.errore));
    return false;
  } catch (errore, traccia) {
    developer.log(
      '$nome: errore inatteso',
      name: 'popi.profilo',
      error: errore,
      stackTrace: traccia,
    );
    if (ref.mounted) {
      scrivi(const StatoOperazioneProfilo(errore: ErroreProfilo.sconosciuto));
    }
    return false;
  }
}

/// Base per le azioni il cui stato è solo uno [StatoOperazioneProfilo].
abstract class OperazioneProfiloNotifier
    extends Notifier<StatoOperazioneProfilo> {
  @override
  StatoOperazioneProfilo build() => StatoOperazioneProfilo.iniziale;

  /// Esegue [operazione] aggiornando lo stato; `true` se è riuscita.
  Future<bool> esegui(String nome, Future<void> Function() operazione) =>
      eseguiOperazioneProfilo(
        nome: nome,
        ref: ref,
        leggi: () => state,
        scrivi: (s) => state = s,
        operazione: operazione,
      );

  /// Riporta lo stato a quello iniziale (es. per nascondere un errore).
  void reimposta() => state = StatoOperazioneProfilo.iniziale;
}
