import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/errore_profilo.dart';
import '../services/servizio_foto.dart';
import 'operazione_profilo.dart';
import 'servizi_provider.dart';

/// "Scatta una foto" / "Scegli dalla galleria" (profilo.md §3.1, §5.2).
///
/// Uso:
/// ```dart
/// final foto = await ref.read(sceltaFotoProvider.notifier).scegli(SorgenteFoto.galleria);
/// if (foto != null) ref.read(bozzaOnboardingProvider.notifier).impostaFoto(foto);
/// // anteprima: Image.memory(foto) (è già il JPEG 512 × 512 che verrà caricato)
/// ```
/// Errori nello stato: `permessoFotoNegato` (con "Apri impostazioni",
/// `letturaZonaProvider.notifier.apriImpostazioniApp()`), `immagineNonValida`.
/// Se il papà annulla: `null` senza errore.
class SceltaFotoNotifier extends OperazioneProfiloNotifier {
  Future<Uint8List?> scegli(SorgenteFoto sorgente) async {
    Uint8List? foto;
    final ok = await esegui('scegliFoto', () async {
      foto = await ref.read(servizioFotoProvider).scegliEdElabora(sorgente);
    });
    return ok ? foto : null;
  }
}

final sceltaFotoProvider =
    NotifierProvider.autoDispose<SceltaFotoNotifier, StatoOperazioneProfilo>(
  SceltaFotoNotifier.new,
);
