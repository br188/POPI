import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_chat.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/costanti_chat.dart';
import '../../../models/validatori_contatti_chat.dart';

/// Barra di scrittura (chat.md §3.2). Riusabile (CM16): riceve solo la
/// funzione [onInvia], che restituisce l'errore di validazione o `null`.
///
/// - campo su più righe (fino a 5 visibili, poi scorre); Invio va a capo;
/// - "Invia" attivo solo con testo non vuoto;
/// - da 900 caratteri compare il contatore "950/1000"; a 1000 il campo non
///   accetta altro; un testo incollato più lungo è troncato con un avviso.
class BarraScrittura extends StatefulWidget {
  const BarraScrittura({
    super.key,
    required this.onInvia,
    this.avviso,
    this.testoVietato,
    this.erroreVietato,
  });

  final ErroreTestoMessaggio? Function(String testo) onInvia;

  /// Avviso fisso e discreto sopra il campo (chat dell'evento).
  final String? avviso;

  /// Controllo prima dell'invio: se `true` il messaggio non parte e si
  /// mostra [erroreVietato].
  final bool Function(String testo)? testoVietato;
  final String? erroreVietato;

  @override
  State<BarraScrittura> createState() => _BarraScritturaState();
}

class _BarraScritturaState extends State<BarraScrittura> {
  final _controller = TextEditingController();
  final _troncato = ValueNotifier<bool>(false);
  bool _vietato = false;

  @override
  void dispose() {
    _controller.dispose();
    _troncato.dispose();
    super.dispose();
  }

  bool get _puoInviare => pulisciTestoMessaggio(_controller.text).isNotEmpty;

  void _invia() {
    if (!_puoInviare) return;
    if (widget.testoVietato?.call(_controller.text) ?? false) {
      setState(() => _vietato = true);
      return;
    }
    final errore = widget.onInvia(_controller.text);
    if (errore == null) {
      _controller.clear();
      _troncato.value = false;
      setState(() => _vietato = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final lunghezza = _controller.text.length;
    final conContatore = lunghezza >= CostantiChat.contatoreDa;
    final pieno = lunghezza >= CostantiChat.testoMassimo;
    return Material(
      color: tema.scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SpaziatureApp.s + 4,
            SpaziatureApp.s,
            SpaziatureApp.s + 4,
            SpaziatureApp.s,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: _troncato,
                builder: (context, troncato, _) => troncato
                    ? Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            bottom: SpaziatureApp.xs,
                          ),
                          child: Text(
                            TestiChat.troncato,
                            key: const Key('chat_troncato'),
                            style: tema.textTheme.bodySmall?.copyWith(
                              color: colori.error,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              if (_vietato && widget.erroreVietato != null)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: SpaziatureApp.xs),
                    child: Text(
                      widget.erroreVietato!,
                      key: const Key('chat_testo_vietato'),
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: colori.error,
                      ),
                    ),
                  ),
                ),
              if (widget.avviso != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: SpaziatureApp.xs),
                  child: Row(
                    key: const Key('chat_avviso_privacy'),
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: colori.onSurfaceVariant,
                      ),
                      const SizedBox(width: SpaziatureApp.xs),
                      Expanded(
                        child: Text(
                          widget.avviso!,
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: colori.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chat_campo'),
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: [
                        _LimiteMessaggio(
                          onTroncato: () => _troncato.value = true,
                        ),
                      ],
                      onChanged: (_) => setState(() => _vietato = false),
                      decoration: InputDecoration(
                        hintText: TestiChat.scritturaSegnaposto,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: SpaziatureApp.m,
                          vertical: SpaziatureApp.s + 4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: SpaziatureApp.s),
                  IconButton.filled(
                    key: const Key('chat_invia'),
                    tooltip: TestiChat.invia,
                    constraints: const BoxConstraints(
                      minWidth: SpaziatureApp.areaMinima,
                      minHeight: SpaziatureApp.areaMinima,
                    ),
                    onPressed: _puoInviare ? _invia : null,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
              if (conContatore)
                Padding(
                  padding: const EdgeInsets.only(top: SpaziatureApp.xs),
                  child: Text(
                    TestiChat.contatore(lunghezza, CostantiChat.testoMassimo),
                    key: const Key('chat_contatore'),
                    textAlign: TextAlign.end,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: pieno ? colori.error : colori.onSurfaceVariant,
                      fontWeight: pieno ? FontWeight.w700 : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tronca a 1000 caratteri (senza spezzare un'emoji) e avvisa se il testo
/// era più lungo (incolla).
class _LimiteMessaggio extends TextInputFormatter {
  _LimiteMessaggio({required this.onTroncato});

  final VoidCallback onTroncato;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue vecchio,
    TextEditingValue nuovo,
  ) {
    if (nuovo.text.length <= CostantiChat.testoMassimo) return nuovo;
    final (testo, _) = troncaTestoMessaggio(nuovo.text);
    // Incollato oltre il limite: avviso; digitato a 1000: nessun avviso.
    if (nuovo.text.length - vecchio.text.length > 1) onTroncato();
    return TextEditingValue(
      text: testo,
      selection: TextSelection.collapsed(offset: testo.length),
    );
  }
}
