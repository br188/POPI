import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/stato_accesso.dart';
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

/// Osservatore del ciclo di vita dell'app (P0.15-O3).
///
/// Quando l'app torna in primo piano ([AppLifecycleState.resumed]) mentre
/// l'utente è nello stato S2 (email non verificata), ricarica l'utente: se nel
/// frattempo ha aperto il link nell'email, `emailVerified` diventa `true`, lo
/// stato cambia e il router porta avanti da solo.
///
/// Regole: al massimo una ricarica per ripresa e nessuna se una è già in corso;
/// gli errori (rete assente compresa) sono ignorati in silenzio, perché il
/// pulsante "Ho confermato" resta disponibile.
class OsservatoreRicontrolloVerifica with WidgetsBindingObserver {
  /// [faseCorrente] dice in che fase è l'utente; [ricarica] ricarica l'utente.
  OsservatoreRicontrolloVerifica({
    required this.faseCorrente,
    required this.ricarica,
  });

  /// Restituisce la fase di accesso attuale.
  final FaseAccesso Function() faseCorrente;

  /// Ricarica l'utente dal server.
  final Future<void> Function() ricarica;

  bool _inCorso = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Il risultato non serve: il router reagisce al cambio di stato.
      ricontrolla();
    }
  }

  /// Esegue il ricontrollo se serve. Utile anche nei test.
  Future<void> ricontrolla() async {
    if (_inCorso || faseCorrente() != FaseAccesso.daVerificare) return;
    _inCorso = true;
    try {
      await ricarica();
    } catch (_) {
      // Rete assente o altro errore: nessun messaggio, si può riprovare a mano.
    } finally {
      _inCorso = false;
    }
  }
}

/// Registra l'osservatore finché il provider è vivo. È tenuto attivo da
/// `statoAccessoProvider`, quindi basta che il router lo osservi.
final ricontrolloVerificaProvider = Provider<void>((ref) {
  final osservatore = OsservatoreRicontrolloVerifica(
    faseCorrente: () =>
        ref.read(flussoStatoAccessoProvider).value?.fase ??
        FaseAccesso.caricamento,
    ricarica: () async {
      await ref.read(servizioAccessoProvider).ricaricaUtente();
    },
  );
  // ensureInitialized è innocuo se il binding esiste già (anche nei test).
  final binding = WidgetsFlutterBinding.ensureInitialized();
  binding.addObserver(osservatore);
  ref.onDispose(() => binding.removeObserver(osservatore));
});
