import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_chat.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/evento.dart';
import '../../../models/messaggio.dart' show Messaggio;
import '../../../models/validatori_contatti_chat.dart';
import '../../../providers/chat_provider.dart';
import '../../../providers/contatti_provider.dart' show profiloPapaProvider;
import '../../../providers/servizi_provider.dart';
import '../../../providers/stato_accesso_provider.dart';
import '../../eventi/widgets/fogli_evento.dart';
import '../../sicurezza/widgets/banner_sospeso.dart';
import '../../sicurezza/widgets/dialoghi_sicurezza.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/barra_scrittura.dart';
import '../widgets/elenco_messaggi.dart';
import '../widgets/foglio_azioni_messaggio.dart';
import '../widgets/scheletro_bolle.dart';

enum _Voce { evento, segnala }

/// Chat dell'evento (`/chat/evento_{id}`, eventi.md §3.8): stessa struttura e
/// stessi widget della chat 1:1, con il titolo e la data dell'evento
/// nell'intestazione e il nome dell'autore sopra ogni gruppo di bolle.
class ConversazioneEventoScreen extends ConsumerStatefulWidget {
  const ConversazioneEventoScreen({super.key, required this.chatId});

  final String chatId;

  @override
  ConsumerState<ConversazioneEventoScreen> createState() =>
      _ConversazioneEventoScreenState();
}

class _ConversazioneEventoScreenState
    extends ConsumerState<ConversazioneEventoScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    ref
        .read(conversazioneEventoProvider(widget.chatId).notifier)
        .impostaPrimoPiano(stato == AppLifecycleState.resumed);
  }

  void _indietro() =>
      context.canPop() ? context.pop() : context.go(Percorsi.messaggi);

  Future<void> _azioniMessaggio(Messaggio m, String nome) async {
    final scelta = await mostraAzioniMessaggio(context, puoSegnalare: true);
    if (scelta == AzioneMessaggio.copia) {
      await copiaTesto(m.testo);
    } else if (scelta == AzioneMessaggio.segnala && mounted) {
      await segnala(
        context,
        ref,
        uid: m.autore,
        nome: nome,
        chatId: widget.chatId,
        messaggio: m,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(conversazioneEventoProvider(widget.chatId));
    final c = ref.read(conversazioneEventoProvider(widget.chatId).notifier);
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid)) ?? '';
    final evento = stato.evento;
    final disponibile =
        stato.disponibilita == DisponibilitaConversazione.disponibile;
    // Nomi degli autori: un profilo per ogni autore diverso.
    final nomi = <String, String>{};
    for (final m in stato.messaggi) {
      if (m.autore == me || nomi.containsKey(m.autore)) continue;
      final p = ref.watch(profiloPapaProvider(m.autore));
      nomi[m.autore] = nomeOSegnaposto(p.value?.nomeVisualizzato);
    }
    String nomeDi(String uid) => nomi[uid] ?? nomeOSegnaposto(null);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('chat_indietro'),
          tooltip: TestiProfilo.indietro,
          icon: const Icon(Icons.arrow_back),
          onPressed: _indietro,
        ),
        titleSpacing: 0,
        title: evento == null
            ? const SizedBox.shrink()
            : _IntestazioneEvento(evento: evento),
        actions: [
          if (evento != null && disponibile)
            PopupMenuButton<_Voce>(
              key: const Key('chat_evento_menu'),
              tooltip: TestiChat.menu,
              onSelected: (v) async {
                switch (v) {
                  case _Voce.evento:
                    context.push(Percorsi.eventoDi(evento.id));
                  case _Voce.segnala:
                    final p = ref
                        .read(profiloPapaProvider(evento.organizzatore))
                        .value;
                    await segnalaEvento(
                      context,
                      ref,
                      eventoId: evento.id,
                      organizzatore: evento.organizzatore,
                      nome: nomeOSegnaposto(p?.nomeVisualizzato),
                    );
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  key: Key('chat_evento_vedi'),
                  value: _Voce.evento,
                  child: Text(TestiEventi.vediEvento),
                ),
                if (evento.organizzatore != me)
                  const PopupMenuItem(
                    key: Key('chat_evento_segnala'),
                    value: _Voce.segnala,
                    child: Text(TestiEventi.segnalaEvento),
                  ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: switch (stato.disponibilita) {
          DisponibilitaConversazione.caricamento => Semantics(
            label: TestiChat.caricamento,
            child: const ScheletroBolle(),
          ),
          DisponibilitaConversazione.nonDisponibile => _NonPartecipi(
            onTorna: () => context.go(Percorsi.messaggi),
          ),
          DisponibilitaConversazione.disponibile => Column(
            children: [
              if (stato.daCache)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: SpaziatureApp.m),
                  child: BannerInfo(
                    icona: Icons.cloud_off_outlined,
                    testo: TestiChat.offline,
                  ),
                ),
              Expanded(
                child: stato.errore != null && stato.messaggi.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(
                            SpaziatureApp.margineSchermata,
                          ),
                          child: StatoMessaggio(
                            icona: Icons.cloud_off_outlined,
                            titolo: TestiChat.perErrore(stato.errore!),
                            azioni: [
                              FilledButton(
                                key: const Key('chat_riprova'),
                                onPressed: () => ref.invalidate(
                                  conversazioneEventoProvider(widget.chatId),
                                ),
                                child: const Text(TestiChat.riprova),
                              ),
                            ],
                          ),
                        ),
                      )
                    : stato.messaggi.isEmpty
                    ? const _ChatVuota()
                    : ElencoMessaggi(
                        messaggi: stato.messaggi,
                        me: me,
                        nomeAutore: nomeDi,
                        nomiSopraLeBolle: true,
                        adesso: ref.watch(orologioProvider),
                        haAltri: stato.haAltri,
                        caricandoPrecedenti: stato.caricandoPrecedenti,
                        errorePrecedenti: stato.errorePrecedenti,
                        onCaricaPrecedenti: c.caricaPrecedenti,
                        onRiprova: c.riprova,
                        onElimina: c.elimina,
                        onAzioni: (m) => _azioniMessaggio(m, nomeDi(m.autore)),
                        etichettaAzioni: (m) => m.autore == me
                            ? TestiChat.menu
                            : TestiChat.segnalaMessaggio,
                      ),
              ),
              _Piede(stato: stato, onInvia: c.invia, tema: tema),
            ],
          ),
        },
      ),
    );
  }
}

class _IntestazioneEvento extends StatelessWidget {
  const _IntestazioneEvento({required this.evento});

  final Evento evento;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final quando = TestiEventi.quandoCard(evento.inizio);
    return Semantics(
      button: true,
      label: TestiEventi.intestazioneChat(evento.titolo, quando),
      excludeSemantics: true,
      child: InkWell(
        key: const Key('chat_intestazione'),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        onTap: () => context.push(Percorsi.eventoDi(evento.id)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SpaziatureApp.areaMinima,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tema.colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.event, color: tema.colorScheme.primary),
              ),
              const SizedBox(width: SpaziatureApp.s + 4),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      evento.titolo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium,
                    ),
                    Text(
                      quando,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NonPartecipi extends StatelessWidget {
  const _NonPartecipi({required this.onTorna});

  final VoidCallback onTorna;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: vincoli.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
              child: StatoMessaggio(
                key: const Key('chat_evento_non_disponibile'),
                icona: Icons.event_busy_outlined,
                titolo: TestiEventi.nonPartecipiPiu,
                azioni: [
                  FilledButton(
                    key: const Key('chat_torna'),
                    onPressed: onTorna,
                    child: const Text(TestiChat.tornaMessaggi),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatVuota extends StatelessWidget {
  const _ChatVuota();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
        child: Column(
          key: const Key('chat_vuota'),
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.forum_outlined,
                size: 48,
                color: tema.colorScheme.primary,
              ),
            ),
            const SizedBox(height: SpaziatureApp.m),
            Text(
              TestiEventi.chatVuotaTitolo,
              textAlign: TextAlign.center,
              style: tema.textTheme.titleMedium,
            ),
            const SizedBox(height: SpaziatureApp.s),
            Text(
              TestiEventi.chatVuotaTesto,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra di scrittura o, a sola lettura, "La chat è chiusa." (§3.8).
class _Piede extends StatelessWidget {
  const _Piede({
    required this.stato,
    required this.onInvia,
    required this.tema,
  });

  final StatoConversazioneEvento stato;
  final ErroreTestoMessaggio? Function(String) onInvia;
  final ThemeData tema;

  @override
  Widget build(BuildContext context) {
    Widget riquadro(Widget figlio) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(SpaziatureApp.m),
        child: figlio,
      ),
    );
    switch (stato.motivoSolaLettura) {
      case null:
        return BarraScrittura(
          onInvia: (t) => onInvia(t),
          avviso: TestiEventi.chatAvvisoContatti,
          testoVietato: testoVietatoNellaChatEvento,
          erroreVietato: TestiEventi.chatTestoVietato,
        );
      case MotivoSolaLetturaEvento.chiusa:
        return riquadro(
          Semantics(
            liveRegion: true,
            child: Text(
              TestiEventi.chatChiusa,
              key: const Key('chat_chiusa'),
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge,
            ),
          ),
        );
      case MotivoSolaLetturaEvento.profiloSospeso:
        return riquadro(const BannerSospeso());
    }
  }
}
