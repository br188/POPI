import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/formati_data.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_evento.dart';
import '../../../models/costanti_eventi.dart';
import '../../../providers/eventi_provider.dart';
import '../../../providers/servizi_provider.dart';

/// Passo 2 "Quando": data, ora (a passi di 15 minuti) e durata (§3.3).
class PassoQuando extends ConsumerStatefulWidget {
  const PassoQuando({super.key, required this.moduloId});

  final String? moduloId;

  @override
  ConsumerState<PassoQuando> createState() => _PassoQuandoState();
}

class _PassoQuandoState extends ConsumerState<PassoQuando> {
  bool _altro = false;

  Future<void> _scegliData() async {
    final adesso = ref.read(orologioProvider)();
    final modulo = ref.read(moduloEventoProvider(widget.moduloId).notifier);
    final attuale = ref.read(moduloEventoProvider(widget.moduloId)).bozza;
    final iniziale = attuale.inizio ?? adesso.add(const Duration(days: 1));
    final data = await showDatePicker(
      context: context,
      initialDate: iniziale.isBefore(adesso) ? adesso : iniziale,
      firstDate: DateTime(adesso.year, adesso.month, adesso.day),
      lastDate: adesso.add(CostantiEventi.anticipoMassimo),
      helpText: TestiEventi.scegliData,
    );
    if (data == null) return;
    final base = attuale.inizio;
    modulo.aggiorna(
      (b) => b.copia(
        inizio: DateTime(
          data.year,
          data.month,
          data.day,
          base?.hour ?? 10,
          base?.minute ?? 0,
        ),
      ),
    );
  }

  Future<void> _scegliOra() async {
    final modulo = ref.read(moduloEventoProvider(widget.moduloId).notifier);
    final attuale = ref.read(moduloEventoProvider(widget.moduloId)).bozza;
    final adesso = ref.read(orologioProvider)();
    final base = attuale.inizio ?? adesso.add(const Duration(days: 1));
    final ora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
      helpText: TestiEventi.scegliOra,
    );
    if (ora == null) return;
    // Passi di 15 minuti: l'ora si arrotonda al quarto d'ora più vicino.
    final passo = CostantiEventi.passoOraMinuti;
    final minuti = ((ora.minute / passo).round() * passo);
    modulo.aggiorna(
      (b) => b.copia(
        inizio: DateTime(
          base.year,
          base.month,
          base.day,
          ora.hour,
          minuti,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(moduloEventoProvider(widget.moduloId));
    final modulo = ref.read(moduloEventoProvider(widget.moduloId).notifier);
    final errori = modulo.errori;
    final b = stato.bozza;
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final durata = b.durata;
    final stepper = _altro ||
        (durata != null && !CostantiEventi.durateProposte.contains(durata));
    final erroreInizio = errori[CampoEvento.inizio];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CampoSelezione(
          chiave: const Key('campo_data'),
          etichetta: TestiEventi.campoData,
          icona: Icons.calendar_today_outlined,
          valore: b.inizio == null
              ? null
              : FormatiData.giornoCompleto(b.inizio!),
          onTap: _scegliData,
        ),
        const SizedBox(height: SpaziatureApp.m),
        _CampoSelezione(
          chiave: const Key('campo_ora'),
          etichetta: TestiEventi.campoOra,
          icona: Icons.schedule_outlined,
          valore: b.inizio == null ? null : TestiEventi.oraDi(b.inizio!),
          onTap: _scegliOra,
        ),
        if (erroreInizio == ErroreCampoEvento.orarioFuoriIntervallo)
          Padding(
            padding: const EdgeInsets.only(top: SpaziatureApp.s),
            child: Semantics(
              liveRegion: true,
              child: Text(
                TestiEventi.orarioNonValido,
                key: const Key('errore_orario'),
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: colori.error,
                ),
              ),
            ),
          ),
        const SizedBox(height: SpaziatureApp.l),
        Semantics(
          header: true,
          child: Text(
            TestiEventi.campoDurata,
            style: tema.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        Wrap(
          spacing: SpaziatureApp.s,
          runSpacing: SpaziatureApp.xs,
          children: [
            for (final d in CostantiEventi.durateProposte)
              ChoiceChip(
                key: Key('durata_${d.inMinutes}'),
                label: Text(TestiEventi.durata(d)),
                selected: durata == d && !stepper,
                onSelected: (_) {
                  setState(() => _altro = false);
                  modulo.aggiorna((x) => x.copia(durata: d));
                },
              ),
            ChoiceChip(
              key: const Key('durata_altro'),
              label: const Text(TestiEventi.durataAltro),
              selected: stepper,
              onSelected: (_) {
                setState(() => _altro = true);
                if (durata == null || CostantiEventi.durateProposte.contains(durata)) {
                  final base = durata ?? const Duration(hours: 1);
                  modulo.aggiorna(
                    (x) => x.copia(
                      durata: base + CostantiEventi.passoDurata,
                    ),
                  );
                }
              },
            ),
          ],
        ),
        if (stepper && durata != null)
          Padding(
            padding: const EdgeInsets.only(top: SpaziatureApp.s),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  key: const Key('durata_meno'),
                  tooltip: TestiEventi.durataMeno,
                  onPressed: durata > CostantiEventi.durataMinima
                      ? () => modulo.aggiorna(
                          (x) => x.copia(
                            durata: durata - CostantiEventi.passoDurata,
                          ),
                        )
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SpaziatureApp.m,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      TestiEventi.durata(durata),
                      key: const Key('durata_valore'),
                      style: tema.textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton.outlined(
                  key: const Key('durata_piu'),
                  tooltip: TestiEventi.durataPiu,
                  onPressed: durata < CostantiEventi.durataMassima
                      ? () => modulo.aggiorna(
                          (x) => x.copia(
                            durata: durata + CostantiEventi.passoDurata,
                          ),
                        )
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Campo a tocco (data, ora): riga alta almeno 48 dp con etichetta e valore.
class _CampoSelezione extends StatelessWidget {
  const _CampoSelezione({
    required this.chiave,
    required this.etichetta,
    required this.icona,
    required this.valore,
    required this.onTap,
  });

  final Key chiave;
  final String etichetta;
  final IconData icona;
  final String? valore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '$etichetta: ${valore ?? 'da scegliere'}',
      child: InkWell(
        key: chiave,
        onTap: onTap,
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: etichetta,
            prefixIcon: Icon(icona),
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 24),
            child: Text(
              valore ?? '',
              style: tema.textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
  }
}
