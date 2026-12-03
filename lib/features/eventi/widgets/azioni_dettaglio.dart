import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/eventi_provider.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import 'fogli_evento.dart';

/// Azione principale in fondo al dettaglio (§3.4): una sola principale, più
/// i pulsanti secondari dell'organizzatore e "Non vengo più".
class AzioniDettaglio extends ConsumerWidget {
  const AzioniDettaglio({super.key, required this.id, required this.stato});

  final String id;
  final StatoDettaglioEvento stato;

  void _avviso(BuildContext context, String testo) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(testo)));
  }

  Future<void> _partecipa(BuildContext context, WidgetRef ref) async {
    final e = stato.evento!;
    if (!await confermaPartecipazione(context, e) || !context.mounted) return;
    final errore = await ref
        .read(azioniEventoProvider(id).notifier)
        .partecipa();
    if (!context.mounted) return;
    _avviso(
      context,
      errore == null
          ? TestiEventi.sonoDentro
          : TestiEventi.perErrore(errore, partecipazione: true),
    );
  }

  Future<void> _ritirati(BuildContext context, WidgetRef ref) async {
    if (!await confermaRitiro(context) || !context.mounted) return;
    final errore = await ref.read(azioniEventoProvider(id).notifier).ritirati();
    if (!context.mounted) return;
    _avviso(
      context,
      errore == null
          ? TestiEventi.tiSeiRitirato
          : TestiEventi.perErrore(errore, partecipazione: true),
    );
  }

  Future<void> _annulla(BuildContext context, WidgetRef ref) async {
    final motivo = await chiediAnnullamento(context);
    if (motivo == null || !context.mounted) return;
    final errore = await ref
        .read(azioniEventoProvider(id).notifier)
        .annulla(motivo);
    if (!context.mounted) return;
    _avviso(
      context,
      errore == null
          ? TestiEventi.eventoAnnullato
          : TestiEventi.perErrore(errore),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = stato.evento;
    if (e == null) return const SizedBox.shrink();
    final inCorso = ref.watch(
      azioniEventoProvider(id).select((s) => s.inCorso),
    );
    final colori = Theme.of(context).colorScheme;
    final apriChat = FilledButton.icon(
      key: const Key('dettaglio_apri_chat'),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(SpaziatureApp.altezzaPulsante),
      ),
      onPressed: () => context.push(Percorsi.chatEventoDi(id)),
      icon: const Icon(Icons.chat_bubble_outline),
      label: const Text(TestiEventi.apriChat),
    );
    Widget disattivato(String testo, Key chiave) => FilledButton(
      key: chiave,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(SpaziatureApp.altezzaPulsante),
      ),
      onPressed: null,
      child: Text(testo),
    );
    Widget leggiChat() => stato.partecipo && stato.chatAperta
        ? OutlinedButton.icon(
            key: const Key('dettaglio_leggi_chat'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(SpaziatureApp.altezzaPulsante),
            ),
            onPressed: () => context.push(Percorsi.chatEventoDi(id)),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text(TestiEventi.leggiChat),
          )
        : const SizedBox.shrink();
    final figli = switch (stato.azione) {
      AzioneEvento.attesa => <Widget>[],
      AzioneEvento.nonDisponibile => <Widget>[],
      AzioneEvento.partecipa => [
        PulsanteConIndicatore(
          chiave: const Key('dettaglio_partecipa'),
          etichetta: TestiEventi.partecipa,
          inCorso: inCorso,
          onPressed: () => _partecipa(context, ref),
        ),
      ],
      AzioneEvento.completo => [
        disattivato(
          TestiEventi.eventoCompleto,
          const Key('dettaglio_completo'),
        ),
      ],
      AzioneEvento.organizzatoreNonDisponibile => [
        disattivato(
          TestiEventi.partecipa,
          const Key('dettaglio_partecipa_disattivato'),
        ),
      ],
      AzioneEvento.partecipo => [
        apriChat,
        TextButton(
          key: const Key('dettaglio_non_vengo'),
          onPressed: inCorso ? null : () => _ritirati(context, ref),
          child: const Text(TestiEventi.nonVengoPiu),
        ),
      ],
      AzioneEvento.organizzo => [
        apriChat,
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('dettaglio_modifica'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(SpaziatureApp.areaMinima),
                ),
                onPressed: () => context.push(Percorsi.eventoModificaDi(id)),
                icon: const Icon(Icons.edit_outlined),
                label: const Text(TestiEventi.modifica),
              ),
            ),
            const SizedBox(width: SpaziatureApp.s + 4),
            Expanded(
              child: OutlinedButton(
                key: const Key('dettaglio_annulla'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colori.error,
                  side: BorderSide(color: colori.error),
                  minimumSize: const Size.fromHeight(SpaziatureApp.areaMinima),
                ),
                onPressed: inCorso ? null : () => _annulla(context, ref),
                child: const Text(TestiEventi.annullaEvento),
              ),
            ),
          ],
        ),
      ],
      AzioneEvento.inCorso => [
        disattivato(
          TestiEventi.eventoInCorso,
          const Key('dettaglio_in_corso'),
        ),
        leggiChat(),
      ],
      AzioneEvento.concluso => [
        disattivato(
          TestiEventi.eventoConcluso,
          const Key('dettaglio_concluso'),
        ),
        leggiChat(),
      ],
      AzioneEvento.annullato => [
        disattivato(
          TestiEventi.eventoAnnullatoPulsante,
          const Key('dettaglio_annullato'),
        ),
        leggiChat(),
      ],
    };
    if (figli.isEmpty) return const SizedBox.shrink();
    return Material(
      color: colori.surface,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SpaziatureApp.margineSchermata,
            SpaziatureApp.s + 4,
            SpaziatureApp.margineSchermata,
            SpaziatureApp.s + 4,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SpaziatureApp.larghezzaMassima,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < figli.length; i++) ...[
                    if (i > 0) const SizedBox(height: SpaziatureApp.s),
                    figli[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
