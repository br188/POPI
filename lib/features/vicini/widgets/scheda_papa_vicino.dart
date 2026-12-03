import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/affidabilita.dart';
import '../../../models/papa_vicino.dart';
import 'avatar_papa.dart';
import 'chip_livello.dart';
import 'etichetta_interesse.dart';

/// Scheda di un papà nell'elenco (papa-vicini.md §3.1): foto, nome, livello,
/// zona, fasce d'età dei figli, fino a 3 interessi (prima quelli in comune).
/// Non mostra distanza numerica, date né presentazione.
class SchedaPapaVicino extends StatelessWidget {
  const SchedaPapaVicino({
    super.key,
    required this.papa,
    required this.livello,
    required this.mieiInteressi,
    required this.onTap,
  });

  final PapaVicino papa;
  final LivelloAffidabilita livello;
  final List<String> mieiInteressi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final p = papa.profilo;
    final comuni = papa.interessiInComune(mieiInteressi);
    final ordinati = [
      ...comuni,
      ...p.interessi.where((i) => !comuni.contains(i)),
    ];
    final visibili = ordinati.take(3).toList();
    final altri = ordinati.length - visibili.length;
    final zona = TestiVicini.zona(p.cittaCasa ?? '', p.quartiere);
    final figli = p.figliFasce.isEmpty ? null : TestiVicini.figli(p.figliFasce);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: TestiVicini.lettoreScheda(
        nome: p.nomeVisualizzato,
        livello: livello,
        zona: zona,
        fascia: papa.fascia,
        inComune: comuni.length,
      ),
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.only(top: SpaziatureApp.s + 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
          side: BorderSide(color: colori.outline.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(SpaziatureApp.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AvatarPapa(papa: papa),
                const SizedBox(width: SpaziatureApp.m - 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: SpaziatureApp.s,
                        runSpacing: SpaziatureApp.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            p.nomeVisualizzato,
                            style: tema.textTheme.titleMedium,
                          ),
                          ChipLivello(livello: livello),
                        ],
                      ),
                      const SizedBox(height: SpaziatureApp.xs),
                      Text(
                        figli == null ? zona : '$zona · $figli',
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: colori.onSurfaceVariant,
                        ),
                      ),
                      if (visibili.isNotEmpty) ...[
                        const SizedBox(height: SpaziatureApp.s),
                        Wrap(
                          spacing: SpaziatureApp.xs + 2,
                          runSpacing: SpaziatureApp.xs + 2,
                          children: [
                            for (final i in visibili)
                              EtichettaInteresse(
                                testo: TestiProfilo.interesse(i),
                                inComune: comuni.contains(i),
                              ),
                            if (altri > 0)
                              EtichettaInteresse(
                                testo: TestiVicini.altriInteressi(altri),
                              ),
                          ],
                        ),
                      ],
                      if (comuni.isNotEmpty) ...[
                        const SizedBox(height: SpaziatureApp.s),
                        Text(
                          TestiVicini.interessiInComune(comuni.length),
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: colori.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
