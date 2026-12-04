import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_chat.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/costanti_contatti.dart';
import '../../../providers/chat_provider.dart';
import '../../../providers/contatti_provider.dart';
import '../../../providers/eventi_provider.dart';
import '../../contatti/widgets/scheda_richiesta.dart';
import '../../contatti/widgets/scheletro_riga.dart';
import '../../sicurezza/widgets/banner_sospeso.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/riga_chat_evento.dart';
import '../widgets/riga_conversazione.dart';

/// Messaggi (`/messaggi`, chat.md §3.1 e contatti.md §3.3): richieste
/// ricevute in cima, poi le conversazioni dalla più recente.
class MessaggiScreen extends ConsumerWidget {
  const MessaggiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final conversazioni = ref.watch(conversazioniProvider);
    final ricevute = ref.watch(richiesteRicevuteProvider);
    final richieste = ricevute.value ?? const [];
    final chatEventi = ref.watch(chatEventiProvider);
    final vuoto =
        conversazioni.vuoto &&
        chatEventi.isEmpty &&
        ricevute.hasValue &&
        richieste.isEmpty;
    // Conversazioni 1:1 e chat degli eventi insieme, dalla più recente
    // (eventi.md §3.8): le righe senza data vanno in fondo.
    final miste = <(DateTime?, Widget)>[
      for (final v in conversazioni.voci)
        (
          v.riepilogo.aggiornataIl ?? v.riepilogo.ultimoMessaggio?.inviatoIl,
          RigaConversazione(voce: v),
        ),
      for (final v in chatEventi)
        (v.ultimoMessaggio?.inviatoIl, RigaChatEvento(voce: v)),
    ];
    final fine = DateTime.fromMillisecondsSinceEpoch(0);
    miste.sort((a, b) => (b.$1 ?? fine).compareTo(a.$1 ?? fine));

    final righe = <Widget>[
      const BannerSospeso(),
      Padding(
        padding: const EdgeInsets.only(top: SpaziatureApp.s),
        child: Text(
          TestiChat.messaggiRiga,
          key: const Key('messaggi_riga'),
          style: tema.textTheme.bodyMedium?.copyWith(
            color: colori.onSurfaceVariant,
          ),
        ),
      ),
      if (conversazioni.daCache)
        const BannerInfo(
          icona: Icons.cloud_off_outlined,
          testo: TestiChat.offline,
        ),
      if (richieste.isNotEmpty) ...[
        const SizedBox(height: SpaziatureApp.l),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  TestiContatti.richiesteTitolo(richieste.length),
                  key: const Key('messaggi_richieste_titolo'),
                  style: tema.textTheme.titleMedium,
                ),
              ),
            ),
            if (richieste.length > CostantiContatti.ricevuteInAnteprima)
              TextButton(
                key: const Key('messaggi_vedi_tutte'),
                onPressed: () => context.push(Percorsi.contatti),
                child: const Text(TestiContatti.vediTutte),
              ),
          ],
        ),
        for (final v in richieste.take(CostantiContatti.ricevuteInAnteprima))
          SchedaRichiesta(voce: v),
      ],
      if (vuoto)
        StatoMessaggio(
          icona: Icons.chat_bubble_outline,
          titolo: TestiChat.vuotoTitolo,
          dettaglio: TestiChat.vuotoTesto,
          azioni: [
            FilledButton(
              key: const Key('messaggi_cerca'),
              onPressed: () => context.go(Percorsi.home),
              child: const Text(TestiChat.cercaPapa),
            ),
          ],
        )
      else ...[
        if (conversazioni.caricamento) ...[
          for (var i = 0; i < 4; i++) const ScheletroRiga(),
        ] else if (conversazioni.errore != null)
          StatoMessaggio(
            icona: Icons.cloud_off_outlined,
            titolo: TestiChat.perErrore(conversazioni.errore!),
            azioni: [
              FilledButton(
                key: const Key('messaggi_riprova'),
                onPressed: () => ref.invalidate(conversazioniProvider),
                child: const Text(TestiChat.riprova),
              ),
            ],
          )
        else if (miste.isNotEmpty) ...[
          const SizedBox(height: SpaziatureApp.l),
          Semantics(
            header: true,
            child: Text(
              TestiChat.conversazioniTitolo,
              style: tema.textTheme.titleMedium,
            ),
          ),
          for (final riga in miste) riga.$2,
          if (conversazioni.haAltre)
            TextButton(
              key: const Key('messaggi_carica_altre'),
              onPressed: () =>
                  ref.read(limiteConversazioniProvider.notifier).caricaAltre(),
              child: const Text(TestiChat.caricaAltre),
            ),
        ],
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          header: true,
          child: Text(
            TestiChat.messaggiTitolo,
            style: tema.textTheme.headlineMedium,
          ),
        ),
        actions: [
          TextButton.icon(
            key: const Key('messaggi_contatti'),
            onPressed: () => context.push(Percorsi.contatti),
            icon: const Icon(Icons.group_outlined),
            label: const Text(TestiChat.contatti),
          ),
          const SizedBox(width: SpaziatureApp.s),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(conversazioniProvider);
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SpaziatureApp.larghezzaMassima,
              ),
              child: ListView(
                key: const Key('messaggi_lista'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  SpaziatureApp.margineSchermata,
                  SpaziatureApp.s,
                  SpaziatureApp.margineSchermata,
                  SpaziatureApp.xl,
                ),
                children: righe,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
