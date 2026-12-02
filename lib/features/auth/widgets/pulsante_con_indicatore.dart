import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Pulsante che si disattiva e mostra un indicatore mentre [inCorso] è `true`
/// (niente doppi invii).
class PulsanteConIndicatore extends StatelessWidget {
  const PulsanteConIndicatore({
    super.key,
    required this.etichetta,
    required this.onPressed,
    this.inCorso = false,
    this.secondario = false,
    this.chiave,
  });

  final String etichetta;
  final VoidCallback? onPressed;
  final bool inCorso;

  /// Stile contornato invece che pieno.
  final bool secondario;

  /// Chiave applicata al pulsante vero e proprio (per i test).
  final Key? chiave;

  @override
  Widget build(BuildContext context) {
    final azione = inCorso ? null : onPressed;
    final contenuto = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (inCorso) ...[
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: SpaziatureApp.s),
        ],
        Flexible(child: Text(etichetta, textAlign: TextAlign.center)),
      ],
    );
    return Semantics(
      container: true,
      button: true,
      enabled: azione != null,
      child: secondario
          ? OutlinedButton(key: chiave, onPressed: azione, child: contenuto)
          : FilledButton(key: chiave, onPressed: azione, child: contenuto),
    );
  }
}
