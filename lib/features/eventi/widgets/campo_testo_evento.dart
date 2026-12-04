import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_eventi.dart';
import '../../../models/bozza_evento.dart';

/// Campo di testo del modulo: tiene il controller allineato al valore della
/// bozza (che può cambiare da fuori, ad esempio con la ricerca del luogo) e
/// mostra il contatore dei caratteri.
class CampoTestoEvento extends StatefulWidget {
  const CampoTestoEvento({
    super.key,
    required this.etichetta,
    required this.valore,
    required this.onCambia,
    required this.massimo,
    this.suggerimento,
    this.aiuto,
    this.errore,
    this.minLines = 1,
    this.maxLines = 1,
    this.contatoreDa = 0,
    this.capitalizzazione = TextCapitalization.sentences,
  });

  final String etichetta;
  final String valore;
  final ValueChanged<String> onCambia;
  final int massimo;
  final String? suggerimento;
  final String? aiuto;
  final String? errore;
  final int minLines;
  final int maxLines;

  /// Il contatore "n/max" compare da questa lunghezza (0 = sempre).
  final int contatoreDa;
  final TextCapitalization capitalizzazione;

  @override
  State<CampoTestoEvento> createState() => _CampoTestoEventoState();
}

class _CampoTestoEventoState extends State<CampoTestoEvento> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.valore);
  }

  @override
  void didUpdateWidget(CampoTestoEvento vecchio) {
    super.didUpdateWidget(vecchio);
    if (widget.valore != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.valore,
        selection: TextSelection.collapsed(offset: widget.valore.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = _controller.text.length;
    return TextField(
      controller: _controller,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      textCapitalization: widget.capitalizzazione,
      keyboardType: widget.maxLines > 1
          ? TextInputType.multiline
          : TextInputType.text,
      inputFormatters: [LengthLimitingTextInputFormatter(widget.massimo)],
      onChanged: (t) {
        widget.onCambia(t);
        setState(() {});
      },
      decoration: InputDecoration(
        labelText: widget.etichetta,
        hintText: widget.suggerimento,
        helperText: widget.aiuto,
        helperMaxLines: 3,
        errorText: widget.errore,
        errorMaxLines: 3,
        alignLabelWithHint: widget.maxLines > 1,
        counterText: n >= widget.contatoreDa
            ? TestiEventi.contatore(n, widget.massimo)
            : '',
      ),
    );
  }
}

/// Testo dell'errore di un campo, mostrato solo quando c'è qualcosa di scritto
/// (il campo vuoto non deve gridare prima che si inizi a scrivere).
String? erroreTesto(
  Map<CampoEvento, ErroreCampoEvento> errori,
  CampoEvento campo,
  String testo, {
  required int min,
  required int max,
  bool ancheSeVuoto = false,
}) {
  final e = errori[campo];
  if (e == null) return null;
  if (testo.trim().isEmpty && !ancheSeVuoto) return null;
  return TestiEventi.errore(e, min: min, max: max);
}
