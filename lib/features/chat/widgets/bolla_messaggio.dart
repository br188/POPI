import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_chat.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/messaggio.dart';

/// Bolla di un messaggio (chat.md §3.2). Riusabile: non sa nulla di contatti
/// o di chat 1:1 (CM16).
///
/// - mio: a destra, colore primario; dell'altro: a sinistra, superficie;
/// - l'ora è sotto la bolla; nessuna spunta di consegna o lettura;
/// - "In invio" (orologio) e "Non inviato · Tocca per riprovare" con
///   "Elimina" sono i soli stati;
/// - testo semplice: link e numeri non sono toccabili;
/// - pressione lunga (o azione di accessibilità) → [onAzioni].
class BollaMessaggio extends StatelessWidget {
  const BollaMessaggio({
    super.key,
    required this.messaggio,
    required this.mio,
    required this.nomeAutore,
    this.onRiprova,
    this.onElimina,
    this.onAzioni,
    this.etichettaAzioni,
  });

  final Messaggio messaggio;
  final bool mio;

  /// Nome per il lettore di schermo ("Luca"); per i miei messaggi "Tu".
  final String nomeAutore;
  final VoidCallback? onRiprova;
  final VoidCallback? onElimina;

  /// Pressione lunga: copia e, per i ricevuti, segnalazione.
  final VoidCallback? onAzioni;

  /// Etichetta dell'azione accessibile (es. "Segnala messaggio").
  final String? etichettaAzioni;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final ora = TestiChat.oraMessaggio(messaggio.inviatoIl);
    final stato = switch (messaggio.stato) {
      StatoMessaggio.inInvio => TestiChat.inInvio.toLowerCase(),
      StatoMessaggio.nonInviato => 'non inviato',
      StatoMessaggio.inviato => null,
    };
    final fondo = mio ? colori.primary : colori.surface;
    final testo = mio ? colori.onPrimary : colori.onSurface;
    final nonInviato = messaggio.stato == StatoMessaggio.nonInviato;
    final raggio = BorderRadius.only(
      topLeft: const Radius.circular(SpaziatureApp.raggio),
      topRight: const Radius.circular(SpaziatureApp.raggio),
      bottomLeft: Radius.circular(mio ? SpaziatureApp.raggio : 4),
      bottomRight: Radius.circular(mio ? 4 : SpaziatureApp.raggio),
    );
    final azioni = onAzioni;
    final larghezzaMax = MediaQuery.sizeOf(context).width * 0.78;
    return Semantics(
      container: true,
      label: TestiChat.bolla(
        autore: mio ? 'Tu' : nomeAutore,
        ora: ora,
        testo: messaggio.testo,
        stato: stato,
      ),
      customSemanticsActions: azioni == null
          ? null
          : {
              CustomSemanticsAction(label: etichettaAzioni ?? TestiChat.menu):
                  azioni,
            },
      child: Padding(
        key: Key('messaggio_${messaggio.id}'),
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: mio
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: GestureDetector(
                onLongPress: onAzioni,
                child: Container(
                  constraints: BoxConstraints(maxWidth: larghezzaMax),
                  padding: const EdgeInsets.symmetric(
                    horizontal: SpaziatureApp.m - 2,
                    vertical: SpaziatureApp.s + 2,
                  ),
                  decoration: BoxDecoration(
                    color: fondo,
                    borderRadius: raggio,
                    border: mio
                        ? null
                        : Border.all(
                            color: colori.outline.withValues(alpha: 0.35),
                          ),
                  ),
                  child: Text(
                    messaggio.testo,
                    style: tema.textTheme.bodyLarge?.copyWith(color: testo),
                  ),
                ),
              ),
            ),
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                child: _Piede(
                  ora: ora,
                  stato: messaggio.stato,
                  nonInviato: nonInviato,
                  onRiprova: onRiprova,
                  onElimina: onElimina,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Piede extends StatelessWidget {
  const _Piede({
    required this.ora,
    required this.stato,
    required this.nonInviato,
    required this.onRiprova,
    required this.onElimina,
  });

  final String ora;
  final StatoMessaggio stato;
  final bool nonInviato;
  final VoidCallback? onRiprova;
  final VoidCallback? onElimina;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final piccolo = tema.textTheme.bodySmall?.copyWith(
      color: colori.onSurfaceVariant,
    );
    if (nonInviato) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.end,
        children: [
          InkWell(
            key: const Key('messaggio_riprova'),
            onTap: onRiprova,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: SpaziatureApp.areaMinima,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 16, color: colori.error),
                  const SizedBox(width: SpaziatureApp.xs),
                  Flexible(
                    child: Text(
                      TestiChat.nonInviato,
                      style: piccolo?.copyWith(
                        color: colori.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          TextButton(
            key: const Key('messaggio_elimina'),
            onPressed: onElimina,
            child: const Text(TestiChat.elimina),
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (stato == StatoMessaggio.inInvio) ...[
          Icon(Icons.schedule, size: 14, color: colori.onSurfaceVariant),
          const SizedBox(width: SpaziatureApp.xs),
          Text(TestiChat.inInvio, style: piccolo),
          if (ora.isNotEmpty) Text(' · ', style: piccolo),
        ],
        if (ora.isNotEmpty) Text(ora, style: piccolo),
      ],
    );
  }
}
