import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_profilo.dart';
import '../../../models/errore_profilo.dart';
import '../../../providers/foto_provider.dart';
import '../../../providers/onboarding_provider.dart';
import '../../../providers/zona_provider.dart';
import '../../../services/servizio_foto.dart';
import '../../auth/widgets/messaggio_errore.dart';
import 'avatar_profilo.dart';

/// Foto profilo facoltativa: cerchio con anteprima, "Aggiungi/Cambia foto"
/// (foglio con fotocamera e galleria) e "Rimuovi foto".
///
/// [fotoEsistenteIl] è la data della foto già salvata (solo in Modifica).
class SelettoreFoto extends ConsumerWidget {
  const SelettoreFoto({
    super.key,
    required this.bozza,
    required this.azioni,
    this.fotoEsistenteIl,
  });

  final BozzaProfilo bozza;
  final MetodiBozza azioni;
  final DateTime? fotoEsistenteIl;

  bool get _mostraEsistente =>
      fotoEsistenteIl != null && !bozza.rimuoviFoto && bozza.fotoNuova == null;
  bool get _haFoto => bozza.fotoNuova != null || _mostraEsistente;

  Future<void> _scegli(BuildContext context, WidgetRef ref) async {
    final sorgente = await showModalBottomSheet<SorgenteFoto>(
      context: context,
      showDragHandle: true,
      builder: (contesto) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('foto_fotocamera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text(TestiProfilo.scattaFoto),
              minTileHeight: SpaziatureApp.areaMinima,
              onTap: () => Navigator.of(contesto).pop(SorgenteFoto.fotocamera),
            ),
            ListTile(
              key: const Key('foto_galleria'),
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(TestiProfilo.scegliGalleria),
              minTileHeight: SpaziatureApp.areaMinima,
              onTap: () => Navigator.of(contesto).pop(SorgenteFoto.galleria),
            ),
          ],
        ),
      ),
    );
    if (sorgente == null) return;
    final foto = await ref.read(sceltaFotoProvider.notifier).scegli(sorgente);
    if (foto != null) azioni.impostaFoto(foto);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scelta = ref.watch(sceltaFotoProvider);
    final errore = scelta.errore;
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _mostraEsistente
            ? AvatarProfiloUtente(
                nome: bozza.nome,
                fotoAggiornataIl: fotoEsistenteIl,
                diametro: 112,
              )
            : AvatarProfilo(
                nome: bozza.nome,
                byteFoto: bozza.fotoNuova,
                diametro: 112,
              ),
        const SizedBox(height: SpaziatureApp.s),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              key: const Key('foto_scegli'),
              onPressed:
                  scelta.inCorso ? null : () => _scegli(context, ref),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(
                  _haFoto ? TestiProfilo.cambiaFoto : TestiProfilo.aggiungiFoto),
            ),
            if (_haFoto)
              TextButton.icon(
                key: const Key('foto_rimuovi'),
                onPressed: azioni.rimuoviFoto,
                icon: const Icon(Icons.delete_outline),
                label: const Text(TestiProfilo.rimuoviFoto),
              ),
          ],
        ),
        Text(
          TestiProfilo.notaFoto,
          textAlign: TextAlign.center,
          style: tema.textTheme.bodySmall
              ?.copyWith(color: tema.colorScheme.onSurfaceVariant),
        ),
        if (errore != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('foto_errore'),
            testo: TestiProfilo.perErrore(errore),
          ),
          if (errore == ErroreProfilo.permessoFotoNegato)
            TextButton(
              key: const Key('foto_impostazioni'),
              onPressed: () => ref
                  .read(letturaZonaProvider.notifier)
                  .apriImpostazioniApp(),
              child: const Text(TestiProfilo.apriImpostazioni),
            ),
        ],
      ],
    );
  }
}
