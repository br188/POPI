import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/evento.dart';

/// Chip di testo con icona opzionale: il significato non è mai solo nel
/// colore (accessibilità).
class ChipEvento extends StatelessWidget {
  const ChipEvento({
    super.key,
    required this.testo,
    this.icona,
    this.evidenziato = false,
    this.errore = false,
  });

  final String testo;
  final IconData? icona;
  final bool evidenziato;
  final bool errore;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final colore = errore
        ? colori.error
        : evidenziato
        ? colori.primary
        : colori.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: evidenziato || errore ? colore.withValues(alpha: 0.12) : null,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: errore || evidenziato ? colore : colori.outline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icona != null) ...[
            Icon(icona, size: 14, color: colore),
            const SizedBox(width: SpaziatureApp.xs),
          ],
          Flexible(
            child: Text(
              testo,
              style: tema.textTheme.labelMedium?.copyWith(
                color: colore,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Testo dei posti ("4 posti liberi", "Ultimo posto", "Completo").
String testoPosti(Evento e) => e.completo
    ? TestiEventi.completo
    : e.ultimoPosto
    ? TestiEventi.ultimoPosto
    : TestiEventi.postiLiberi(e.postiLiberi);

/// Card dell'evento (eventi.md §3.1): data in evidenza, titolo, luogo e
/// distanza, chip, posti. Nessun nome di partecipante, nessuna foto.
class SchedaEvento extends StatelessWidget {
  const SchedaEvento({
    super.key,
    required this.evento,
    this.distanzaKm,
    this.cambiato = false,
    this.onTap,
    this.compatta = false,
  });

  final Evento evento;
  final int? distanzaKm;
  final bool cambiato;
  final VoidCallback? onTap;

  /// Versione per la mappa e per l'anteprima del riepilogo.
  final bool compatta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final e = evento;
    final stato = e.annullato ? TestiEventi.annullato : testoPosti(e);
    final distanza = distanzaKm == null
        ? ''
        : ' · ${TestiEventi.distanza(distanzaKm!)}';
    return Semantics(
      button: onTap != null,
      excludeSemantics: true,
      label: TestiEventi.cardEtichetta(
        e: e,
        distanzaKm: distanzaKm,
        stato: cambiato ? '${TestiEventi.cambiato}. $stato' : stato,
      ),
      child: Card(
        key: Key('evento_${e.id}'),
        margin: const EdgeInsets.only(top: SpaziatureApp.s + 4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(SpaziatureApp.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.event_outlined, size: 18, color: colori.primary),
                    const SizedBox(width: SpaziatureApp.s),
                    Expanded(
                      child: Text(
                        TestiEventi.quandoCard(e.inizio),
                        style: tema.textTheme.titleSmall?.copyWith(
                          color: colori.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (cambiato)
                      const ChipEvento(
                        testo: TestiEventi.cambiato,
                        icona: Icons.edit_calendar_outlined,
                        evidenziato: true,
                      ),
                  ],
                ),
                const SizedBox(height: SpaziatureApp.xs + 2),
                Text(
                  e.titolo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tema.textTheme.titleMedium,
                ),
                const SizedBox(height: SpaziatureApp.xs),
                Text(
                  '${TestiEventi.luogoComune(e)}$distanza',
                  maxLines: compatta ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colori.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: SpaziatureApp.s + 2),
                Wrap(
                  spacing: SpaziatureApp.s,
                  runSpacing: SpaziatureApp.s,
                  children: [
                    ChipEvento(
                      testo: e.conBambini
                          ? TestiEventi.conBambiniFasce(e.fasceBambini)
                          : TestiEventi.soloPapa,
                      icona: e.conBambini
                          ? Icons.child_care_outlined
                          : Icons.groups_outlined,
                    ),
                    if (e.gratuito) const ChipEvento(testo: TestiEventi.gratis),
                    ChipEvento(
                      testo: stato,
                      icona: e.annullato
                          ? Icons.cancel_outlined
                          : e.completo
                          ? Icons.block
                          : Icons.event_seat_outlined,
                      errore: e.annullato,
                      evidenziato: !e.annullato && e.ultimoPosto,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
