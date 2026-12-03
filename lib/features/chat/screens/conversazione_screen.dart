import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_chat.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/messaggio.dart' show Messaggio;
import '../../../models/profilo.dart';
import '../../../models/validatori_contatti_chat.dart';
import '../../../providers/chat_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../../providers/stato_accesso_provider.dart';
import '../../profilo/widgets/avatar_altro.dart';
import '../../contatti/widgets/azioni_contatti.dart';
import '../../sicurezza/widgets/banner_sospeso.dart';
import '../../sicurezza/widgets/dialoghi_sicurezza.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/barra_scrittura.dart';
import '../widgets/elenco_messaggi.dart';
import '../widgets/foglio_azioni_messaggio.dart';
import '../widgets/scheletro_bolle.dart';

enum _Voce { scheda, segnala, blocca, rimuovi }

/// Conversazione (`/chat/:chatId`, chat.md §3.2, §3.3): intestazione con
/// l'altro papà, messaggi, barra di scrittura o motivo per cui non si può
/// scrivere.
class ConversazioneScreen extends ConsumerStatefulWidget {
  const ConversazioneScreen({super.key, required this.chatId});

  final String chatId;

  @override
  ConsumerState<ConversazioneScreen> createState() =>
      _ConversazioneScreenState();
}

class _ConversazioneScreenState extends ConsumerState<ConversazioneScreen>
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

  /// I non letti si azzerano solo con l'app in primo piano (§4.3).
  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    ref
        .read(conversazioneProvider(widget.chatId).notifier)
        .impostaPrimoPiano(stato == AppLifecycleState.resumed);
  }

  void _indietro() =>
      context.canPop() ? context.pop() : context.go(Percorsi.messaggi);

  Future<void> _voce(_Voce v, String altro, String nome) async {
    switch (v) {
      case _Voce.scheda:
        context.push(Percorsi.papaDi(altro));
      case _Voce.rimuovi:
        await rimuoviContatto(context, ref, uid: altro, nome: nome);
      case _Voce.segnala:
        final bloccato = await segnala(context, ref, uid: altro, nome: nome);
        if (bloccato && mounted) context.go(Percorsi.messaggi);
      case _Voce.blocca:
        final bloccato = await bloccaConDialogo(
          context,
          ref,
          uid: altro,
          nome: nome,
        );
        if (bloccato && mounted) context.go(Percorsi.messaggi);
    }
  }

  Future<void> _azioniMessaggio(Messaggio m, String altro, String nome) async {
    final scelta = await mostraAzioniMessaggio(
      context,
      puoSegnalare: m.autore == altro,
    );
    if (scelta == AzioneMessaggio.copia) {
      await copiaTesto(m.testo);
    } else if (scelta == AzioneMessaggio.segnala && mounted) {
      final bloccato = await segnala(
        context,
        ref,
        uid: altro,
        nome: nome,
        chatId: widget.chatId,
        messaggio: m,
      );
      if (bloccato && mounted) context.go(Percorsi.messaggi);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(conversazioneProvider(widget.chatId));
    final notificatore = ref.read(
      conversazioneProvider(widget.chatId).notifier,
    );
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid)) ?? '';
    final altro = stato.altro;
    final profilo = stato.profiloAltro.value;
    final nome = nomeOSegnaposto(profilo?.nomeVisualizzato);
    final disponibile =
        stato.disponibilita == DisponibilitaConversazione.disponibile;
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
        title: altro == null || !disponibile
            ? const SizedBox.shrink()
            : _Intestazione(
                altro: altro,
                nome: nome,
                profilo: stato.profiloAltro,
              ),
        actions: [
          if (altro != null && disponibile)
            PopupMenuButton<_Voce>(
              key: const Key('chat_menu'),
              tooltip: TestiChat.menu,
              onSelected: (v) => _voce(v, altro, nome),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  key: Key('chat_menu_scheda'),
                  value: _Voce.scheda,
                  child: Text(TestiChat.vediScheda),
                ),
                PopupMenuItem(
                  key: const Key('chat_menu_segnala'),
                  value: _Voce.segnala,
                  child: Text(TestiContatti.segnala(nome)),
                ),
                PopupMenuItem(
                  key: const Key('chat_menu_blocca'),
                  value: _Voce.blocca,
                  child: Text(TestiContatti.blocca(nome)),
                ),
                if (stato.motivoSolaLettura == null)
                  const PopupMenuItem(
                    key: Key('chat_menu_rimuovi'),
                    value: _Voce.rimuovi,
                    child: Text(TestiContatti.rimuoviContatto),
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
          DisponibilitaConversazione.nonDisponibile => _NonDisponibile(
            onTorna: () => context.go(Percorsi.messaggi),
          ),
          DisponibilitaConversazione.disponibile => Column(
            children: [
              if (stato.daCache)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SpaziatureApp.m,
                  ),
                  child: const BannerInfo(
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
                                  conversazioneProvider(widget.chatId),
                                ),
                                child: const Text(TestiChat.riprova),
                              ),
                            ],
                          ),
                        ),
                      )
                    : stato.vuota
                    ? _ConversazioneVuota(nome: nome)
                    : ElencoMessaggi(
                        messaggi: stato.messaggi,
                        me: me,
                        nomeAutore: (_) => nome,
                        adesso: ref.watch(orologioProvider),
                        haAltri: stato.haAltri,
                        caricandoPrecedenti: stato.caricandoPrecedenti,
                        errorePrecedenti: stato.errorePrecedenti,
                        onCaricaPrecedenti: notificatore.caricaPrecedenti,
                        onRiprova: notificatore.riprova,
                        onElimina: notificatore.elimina,
                        onAzioni: altro == null
                            ? null
                            : (m) => _azioniMessaggio(m, altro, nome),
                        etichettaAzioni: (m) => m.autore == altro
                            ? TestiChat.segnalaMessaggio
                            : TestiChat.menu,
                      ),
              ),
              _PiedeConversazione(
                stato: stato,
                altro: altro,
                onInvia: notificatore.invia,
                tema: tema,
              ),
            ],
          ),
        },
      ),
    );
  }
}

/// Conversazione non disponibile (BUG-007): il contenuto è centrato quando
/// ci sta, ma scorre quando il testo è ingrandito (es. 200%) e non va in
/// overflow.
class _NonDisponibile extends StatelessWidget {
  const _NonDisponibile({required this.onTorna});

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
                icona: Icons.chat_bubble_outline,
                titolo: TestiChat.nonDisponibile,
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

class _Intestazione extends StatelessWidget {
  const _Intestazione({
    required this.altro,
    required this.nome,
    required this.profilo,
  });

  final String altro;
  final String nome;
  final AsyncValue<Profilo?> profilo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final p = profilo.value;
    final zona = p == null
        ? ''
        : TestiVicini.zona(p.cittaCasa ?? '', p.quartiere);
    return Semantics(
      button: true,
      label: TestiChat.intestazioneApri(nome),
      excludeSemantics: true,
      child: InkWell(
        key: const Key('chat_intestazione'),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        onTap: () => context.push(Percorsi.papaDi(altro)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SpaziatureApp.areaMinima,
          ),
          child: Row(
            children: [
              AvatarAltro(uid: altro, profilo: profilo, diametro: 40),
              const SizedBox(width: SpaziatureApp.s + 4),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium,
                    ),
                    if (zona.isNotEmpty)
                      Text(
                        zona,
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

class _ConversazioneVuota extends StatelessWidget {
  const _ConversazioneVuota({required this.nome});

  final String nome;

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
                Icons.waving_hand_outlined,
                size: 48,
                color: tema.colorScheme.primary,
              ),
            ),
            const SizedBox(height: SpaziatureApp.m),
            Text(
              TestiChat.vuotaTitolo(nome),
              textAlign: TextAlign.center,
              style: tema.textTheme.titleMedium,
            ),
            const SizedBox(height: SpaziatureApp.s),
            Text(
              TestiChat.vuotaConsiglio,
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

/// Barra di scrittura oppure, se non si può scrivere, il motivo (§3.2).
class _PiedeConversazione extends StatelessWidget {
  const _PiedeConversazione({
    required this.stato,
    required this.altro,
    required this.onInvia,
    required this.tema,
  });

  final StatoConversazione stato;
  final String? altro;
  final ErroreTestoMessaggio? Function(String) onInvia;
  final ThemeData tema;

  @override
  Widget build(BuildContext context) {
    Widget riquadro(List<Widget> figli) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(SpaziatureApp.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: figli,
        ),
      ),
    );
    switch (stato.motivoSolaLettura) {
      case null:
        return BarraScrittura(onInvia: (t) => onInvia(t));
      case MotivoSolaLettura.contattoChiuso:
        return riquadro([
          Semantics(
            liveRegion: true,
            child: Text(
              TestiChat.nonPiuInContatto,
              key: const Key('chat_non_in_contatto'),
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge,
            ),
          ),
          if (stato.puoChiedereDiNuovo && altro != null)
            TextButton(
              key: const Key('chat_chiedi_di_nuovo'),
              onPressed: () => context.push(Percorsi.papaDi(altro!)),
              child: const Text(TestiChat.chiediDiNuovo),
            ),
        ]);
      case MotivoSolaLettura.altroNonDisponibile:
        return riquadro([
          Text(
            TestiChat.nonDisponibile,
            key: const Key('chat_altro_non_disponibile'),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyLarge,
          ),
        ]);
      case MotivoSolaLettura.profiloSospeso:
        return riquadro([const BannerSospeso()]);
    }
  }
}
