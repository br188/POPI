import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/affidabilita.dart';
import '../../../models/evento.dart';
import '../../../providers/eventi_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../contatti/widgets/avatar_altro.dart';
import '../../sicurezza/widgets/dialoghi_sicurezza.dart';
import '../../vicini/widgets/chip_livello.dart';
import 'fogli_evento.dart';
import 'mappa_eventi.dart';
import 'scheda_evento.dart';

/// Titolo di sezione del dettaglio.
class TitoloSezione extends StatelessWidget {
  const TitoloSezione(this.testo, {super.key});

  final String testo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: SpaziatureApp.l,
        bottom: SpaziatureApp.s,
      ),
      child: Semantics(
        header: true,
        child: Text(testo, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

/// Riga "icona + testo" (data, posti, costo).
class RigaInfo extends StatelessWidget {
  const RigaInfo({super.key, required this.icona, required this.testo});

  final IconData icona;
  final String testo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(icona, size: 20, color: tema.colorScheme.primary),
          ),
          const SizedBox(width: SpaziatureApp.s + 4),
          Expanded(child: Text(testo, style: tema.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

/// Organizzatore: foto, nome e chip del livello; tocco → scheda del papà.
/// Profilo non leggibile: "Organizzatore non disponibile".
class RigaOrganizzatore extends ConsumerWidget {
  const RigaOrganizzatore({super.key, required this.stato});

  final StatoDettaglioEvento stato;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = stato.evento!;
    final tema = Theme.of(context);
    final profilo = stato.profiloOrganizzatore;
    final p = profilo.value;
    final disponibile = p != null;
    final adesso = ref.watch(orologioProvider)();
    final nome = disponibile
        ? p.nomeVisualizzato
        : (profilo.hasValue ? TestiEventi.organizzatoreNonDisponibile : '');
    return Semantics(
      button: disponibile,
      label: '${TestiEventi.organizzatore} $nome',
      excludeSemantics: true,
      child: InkWell(
        key: const Key('dettaglio_organizzatore'),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        onTap: disponibile
            ? () => context.push(Percorsi.papaDi(e.organizzatore))
            : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              AvatarAltro(
                uid: e.organizzatore,
                profilo: profilo,
                diametro: 44,
              ),
              const SizedBox(width: SpaziatureApp.s + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TestiEventi.organizzatore,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      nome,
                      style: tema.textTheme.titleMedium?.copyWith(
                        color: disponibile
                            ? null
                            : tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (disponibile) ...[
                const SizedBox(width: SpaziatureApp.s),
                ChipLivello(livello: livelloAffidabilita(p, adesso)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Luogo: nome, indirizzo, comune, distanza, mappa piccola non interattiva e
/// "Apri in Mappe" (solo il luogo pubblico, mai la posizione di un papà).
class SezioneLuogo extends StatelessWidget {
  const SezioneLuogo({super.key, required this.evento, this.distanzaKm});

  final Evento evento;
  final int? distanzaKm;

  Future<void> _apriMappe(BuildContext context) async {
    final p = evento.luogo;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query='
      '${p.latitudine},${p.longitudine}',
    );
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(TestiEventi.mappeNonApribili)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final e = evento;
    final riga2 = [
      if (e.indirizzo.isNotEmpty) e.indirizzo,
      if (e.comune.isNotEmpty) e.comune,
      if (distanzaKm != null) TestiEventi.distanza(distanzaKm!),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RigaInfo(icona: Icons.place_outlined, testo: e.luogoNome),
        if (riga2.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 28, top: SpaziatureApp.xs),
            child: Text(
              riga2,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: SpaziatureApp.s + 4),
        MappaEventi(
          key: const Key('dettaglio_mappa'),
          centro: e.luogo,
          zoom: 15,
          altezza: 140,
          interattiva: false,
          etichetta: TestiEventi.mappaLuogoEtichetta,
          segnaposti: [
            SegnapostoEvento(
              id: e.id,
              punto: e.luogo,
              etichetta: TestiEventi.luogoScelto,
              selezionato: true,
            ),
          ],
        ),
        const SizedBox(height: SpaziatureApp.s),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const Key('dettaglio_apri_mappe'),
            onPressed: () => _apriMappe(context),
            icon: const Icon(Icons.map_outlined),
            label: const Text(TestiEventi.apriInMappe),
          ),
        ),
      ],
    );
  }
}

/// Partecipanti: elenco solo a chi partecipa o organizza (CE16).
class SezionePartecipanti extends ConsumerWidget {
  const SezionePartecipanti({super.key, required this.id, required this.stato});

  final String id;
  final StatoDettaglioEvento stato;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    if (!stato.partecipo) {
      return Text(
        TestiEventi.partecipaPerVedere,
        key: const Key('partecipa_per_vedere'),
        style: tema.textTheme.bodyMedium?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
        ),
      );
    }
    final voci = ref.watch(partecipantiEventoProvider(id));
    return voci.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(SpaziatureApp.m),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Text(
        TestiEventi.erroreGenerico,
        style: tema.textTheme.bodyMedium,
      ),
      data: (lista) => Column(
        key: const Key('elenco_partecipanti'),
        children: [
          for (final v in lista)
            _RigaPartecipante(voce: v),
        ],
      ),
    );
  }
}

class _RigaPartecipante extends StatelessWidget {
  const _RigaPartecipante({required this.voce});

  final VocePartecipante voce;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final p = voce.profilo.value;
    final nome = p?.nomeVisualizzato ??
        (voce.profilo.hasValue ? TestiEventi.profiloNonDisponibile : '');
    return Semantics(
      button: p != null,
      label: voce.organizzatore ? '$nome, ${TestiEventi.organizza}' : nome,
      excludeSemantics: true,
      child: InkWell(
        key: Key('partecipante_${voce.uid}'),
        onTap: p == null ? null : () => context.push(Percorsi.papaDi(voce.uid)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              AvatarAltro(uid: voce.uid, profilo: voce.profilo, diametro: 40),
              const SizedBox(width: SpaziatureApp.s + 4),
              Expanded(
                child: Text(
                  nome,
                  style: tema.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (voce.organizzatore)
                const ChipEvento(
                  testo: TestiEventi.organizza,
                  icona: Icons.star_outline,
                  evidenziato: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Voci del menu "⋯" del dettaglio.
enum VoceMenuEvento { segnala, blocca }

/// Menu "⋯": "Segnala evento" (non per l'organizzatore) e "Blocca [nome]".
class MenuEvento extends ConsumerWidget {
  const MenuEvento({super.key, required this.stato});

  final StatoDettaglioEvento stato;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = stato.evento;
    if (e == null || stato.organizzo) return const SizedBox.shrink();
    final nome = stato.profiloOrganizzatore.value?.nomeVisualizzato;
    final nomeBlocco = nomeOSegnaposto(nome);
    return PopupMenuButton<VoceMenuEvento>(
      key: const Key('dettaglio_menu'),
      tooltip: TestiEventi.menu,
      onSelected: (v) async {
        switch (v) {
          case VoceMenuEvento.segnala:
            final bloccato = await segnalaEvento(
              context,
              ref,
              eventoId: e.id,
              organizzatore: e.organizzatore,
              nome: nomeBlocco,
            );
            if (bloccato && context.mounted) context.go(Percorsi.eventi);
          case VoceMenuEvento.blocca:
            final bloccato = await bloccaConDialogo(
              context,
              ref,
              uid: e.organizzatore,
              nome: nomeBlocco,
            );
            if (bloccato && context.mounted) context.go(Percorsi.eventi);
        }
      },
      itemBuilder: (_) => [
        if (stato.puoSegnalare)
          const PopupMenuItem(
            key: Key('menu_segnala_evento'),
            value: VoceMenuEvento.segnala,
            child: Text(TestiEventi.segnalaEvento),
          ),
        PopupMenuItem(
          key: const Key('menu_blocca_organizzatore'),
          value: VoceMenuEvento.blocca,
          child: Text(TestiEventi.bloccaOrganizzatore(nomeBlocco)),
        ),
      ],
    );
  }
}
