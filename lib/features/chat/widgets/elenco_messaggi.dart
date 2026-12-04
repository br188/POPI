import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/formati_data.dart';
import '../../../core/testi/testi_chat.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/messaggio.dart';
import 'bolla_messaggio.dart';
import 'separatore_giorno.dart';

/// Elenco dei messaggi di una conversazione (chat.md §3.2, §3.3).
/// Riusabile (CM16): non conosce contatti né chat 1:1.
///
/// Lista rovesciata (i più recenti in basso, posizione 0 = in fondo):
/// - le pagine vecchie si aggiungono in cima senza spostare la lettura;
/// - quando restano pochi messaggi alla cima chiede [onCaricaPrecedenti];
/// - se arrivano messaggi nuovi mentre si legge in alto compare
///   "Nuovi messaggi ↓" e la posizione di lettura non salta;
/// - un messaggio scritto da me porta sempre in fondo.
class ElencoMessaggi extends StatefulWidget {
  const ElencoMessaggi({
    super.key,
    required this.messaggi,
    required this.me,
    required this.nomeAutore,
    required this.adesso,
    required this.haAltri,
    required this.caricandoPrecedenti,
    required this.errorePrecedenti,
    required this.onCaricaPrecedenti,
    this.onRiprova,
    this.onElimina,
    this.onAzioni,
    this.etichettaAzioni,
    this.nomiSopraLeBolle = false,
  });

  /// In ordine cronologico (il più recente in fondo).
  final List<Messaggio> messaggi;
  final String me;

  /// Nome dell'autore per il lettore di schermo.
  final String Function(String uidAutore) nomeAutore;
  final DateTime Function() adesso;
  final bool haAltri;
  final bool caricandoPrecedenti;
  final bool errorePrecedenti;
  final VoidCallback onCaricaPrecedenti;
  final void Function(String id)? onRiprova;
  final void Function(String id)? onElimina;

  /// Pressione lunga su una bolla (copia / segnala).
  final void Function(Messaggio messaggio)? onAzioni;
  final String Function(Messaggio messaggio)? etichettaAzioni;

  /// Chat di gruppo (evento): il nome dell'autore compare sopra ogni gruppo
  /// di bolle degli altri (eventi.md §3.8).
  final bool nomiSopraLeBolle;

  @override
  State<ElencoMessaggi> createState() => _ElencoMessaggiState();
}

class _ElencoMessaggiState extends State<ElencoMessaggi> {
  /// A quanti pixel dalla cima si chiede la pagina (circa 5 messaggi).
  static const double _sogliaCima = 5 * 64.0;

  final _scroll = ScrollController();
  bool _nuoviMessaggi = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_aggiorna);
    _dopoIlFotogramma();
  }

  @override
  void didUpdateWidget(ElencoMessaggi vecchio) {
    super.didUpdateWidget(vecchio);
    final nuovo = widget.messaggi.lastOrNull;
    final prima = vecchio.messaggi.lastOrNull;
    if (nuovo != null && prima != null && nuovo.id != prima.id) {
      if (nuovo.mio(widget.me)) {
        // Ho scritto io: in fondo.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) {
            _scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      } else if (_scroll.hasClients && _scroll.offset > 80) {
        // Leggo più in alto: la lettura non salta, si offre il ritorno.
        final massimoPrima = _scroll.position.maxScrollExtent;
        final offsetPrima = _scroll.offset;
        _nuoviMessaggi = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_scroll.hasClients) return;
          final delta = _scroll.position.maxScrollExtent - massimoPrima;
          if (delta > 0) _scroll.jumpTo(offsetPrima + delta);
        });
      }
    }
    _dopoIlFotogramma();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _dopoIlFotogramma() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _controllaPagina());
  }

  void _aggiorna() {
    if (_nuoviMessaggi && _scroll.hasClients && _scroll.offset <= 80) {
      setState(() => _nuoviMessaggi = false);
    }
    _controllaPagina();
  }

  /// Chiede la pagina precedente se si è vicini alla cima, o se la lista è
  /// troppo corta per scorrere.
  void _controllaPagina() {
    if (!mounted ||
        !widget.haAltri ||
        widget.caricandoPrecedenti ||
        widget.errorePrecedenti ||
        !_scroll.hasClients) {
      return;
    }
    final p = _scroll.position;
    if (p.maxScrollExtent - p.pixels < _sogliaCima) {
      widget.onCaricaPrecedenti();
    }
  }

  void _inFondo() {
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
    setState(() => _nuoviMessaggi = false);
  }

  /// Righe dalla più recente alla più vecchia (lista rovesciata): bolle e
  /// separatori di giorno.
  List<Widget> _righe() {
    final adesso = widget.adesso();
    final righe = <Widget>[];
    final m = widget.messaggi;
    for (var i = 0; i < m.length; i++) {
      final msg = m[i];
      final precedenteMsg = i > 0 ? m[i - 1] : null;
      final inizioGruppo =
          precedenteMsg == null ||
          precedenteMsg.autore != msg.autore ||
          (msg.inviatoIl != null &&
              precedenteMsg.inviatoIl != null &&
              !FormatiData.stessoGiorno(
                msg.inviatoIl!,
                precedenteMsg.inviatoIl!,
              ));
      final data = msg.inviatoIl;
      final precedente = i > 0 ? m[i - 1].inviatoIl : null;
      final nuovoGiorno =
          data != null &&
          (precedente == null || !FormatiData.stessoGiorno(data, precedente));
      if (nuovoGiorno) {
        righe.add(
          SeparatoreGiorno(
            key: Key('giorno_$i'),
            testo: FormatiData.separatore(data, adesso),
          ),
        );
      }
      if (widget.nomiSopraLeBolle && !msg.mio(widget.me) && inizioGruppo) {
        righe.add(_nomeAutore(widget.nomeAutore(msg.autore), msg.id));
      }
      righe.add(_bolla(msg));
    }
    return righe.reversed.toList();
  }

  /// Nome dell'autore sopra il gruppo di bolle (il lettore di schermo lo
  /// legge già nell'etichetta della bolla: qui è escluso).
  Widget _nomeAutore(String nome, String id) {
    final tema = Theme.of(context);
    return ExcludeSemantics(
      child: Padding(
        key: Key('autore_$id'),
        padding: const EdgeInsets.only(
          top: SpaziatureApp.s,
          left: 4,
          bottom: 2,
        ),
        child: Text(
          nome,
          style: tema.textTheme.labelMedium?.copyWith(
            color: tema.colorScheme.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _bolla(Messaggio msg) {
    final mio = msg.mio(widget.me);
    final azioni = widget.onAzioni;
    return Align(
      alignment: mio ? Alignment.centerRight : Alignment.centerLeft,
      child: BollaMessaggio(
        messaggio: msg,
        mio: mio,
        nomeAutore: widget.nomeAutore(msg.autore),
        onRiprova: () => widget.onRiprova?.call(msg.id),
        onElimina: () => widget.onElimina?.call(msg.id),
        onAzioni: azioni == null ? null : () => azioni(msg),
        etichettaAzioni: widget.etichettaAzioni?.call(msg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final righe = _righe();
    // In una lista rovesciata l'ultimo elemento è in cima.
    final cima = Padding(
      padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.m),
      child: _Cima(
        caricando: widget.caricandoPrecedenti,
        errore: widget.errorePrecedenti,
        inizio: !widget.haAltri,
        onRiprova: widget.onCaricaPrecedenti,
      ),
    );
    return Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SpaziatureApp.larghezzaMassima,
            ),
            child: ListView.builder(
              key: const Key('chat_elenco'),
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.symmetric(
                horizontal: SpaziatureApp.m,
                vertical: SpaziatureApp.s,
              ),
              itemCount: righe.length + 1,
              itemBuilder: (context, i) => i == righe.length ? cima : righe[i],
            ),
          ),
        ),
        if (_nuoviMessaggi)
          Positioned(
            bottom: SpaziatureApp.s,
            left: 0,
            right: 0,
            child: Center(
              child: FilledButton.icon(
                key: const Key('chat_nuovi_messaggi'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(
                    SpaziatureApp.areaMinima,
                    SpaziatureApp.areaMinima,
                  ),
                ),
                onPressed: _inFondo,
                icon: const Icon(Icons.arrow_downward, size: 18),
                label: Text(
                  TestiChat.nuoviMessaggi,
                  style: tema.textTheme.labelLarge?.copyWith(
                    color: tema.colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// In cima all'elenco: indicatore, errore con "Riprova" oppure "Inizio della
/// conversazione".
class _Cima extends StatelessWidget {
  const _Cima({
    required this.caricando,
    required this.errore,
    required this.inizio,
    required this.onRiprova,
  });

  final bool caricando;
  final bool errore;
  final bool inizio;
  final VoidCallback onRiprova;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final grigio = tema.colorScheme.onSurfaceVariant;
    if (caricando) {
      return Center(
        child: Semantics(
          label: TestiChat.caricandoPrecedenti,
          child: const SizedBox(
            key: Key('chat_caricando_precedenti'),
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    if (errore) {
      return Column(
        children: [
          Text(
            TestiChat.precedentiErrore,
            key: const Key('chat_precedenti_errore'),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(color: grigio),
          ),
          TextButton(
            key: const Key('chat_precedenti_riprova'),
            onPressed: onRiprova,
            child: const Text(TestiChat.riprova),
          ),
        ],
      );
    }
    if (inizio) {
      return Text(
        TestiChat.inizio,
        key: const Key('chat_inizio'),
        textAlign: TextAlign.center,
        style: tema.textTheme.bodySmall?.copyWith(color: grigio),
      );
    }
    return const SizedBox(height: 1);
  }
}

/// Copia negli appunti (usata dal foglio delle azioni di un messaggio).
Future<void> copiaTesto(String testo) =>
    Clipboard.setData(ClipboardData(text: testo));
