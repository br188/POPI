import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/geo/geohash.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_evento.dart';
import '../../../models/costanti_eventi.dart';
import '../../../models/errore_eventi.dart';
import '../../../providers/citta_provider.dart';
import '../../../providers/eventi_provider.dart';
import 'campo_testo_evento.dart';
import 'mappa_eventi.dart';

/// Passo 3 "Dove": mappa con segnaposto da spostare, ricerca del luogo,
/// nome, indirizzo e conferma del luogo pubblico (§3.3, CE5, CE6).
///
/// Non chiede mai il permesso di posizione: la mappa parte dal luogo attivo
/// scelto nella barra della città (o da una vista sull'Italia).
class PassoDove extends ConsumerStatefulWidget {
  const PassoDove({super.key, required this.moduloId});

  final String? moduloId;

  @override
  ConsumerState<PassoDove> createState() => _PassoDoveState();
}

class _PassoDoveState extends ConsumerState<PassoDove> {
  static const Punto _centroItalia = Punto(42.5, 12.5);

  final _ricerca = TextEditingController();
  ErroreEventi? _erroreMappa;
  bool _cercaPremuto = false;

  @override
  void dispose() {
    _ricerca.dispose();
    super.dispose();
  }

  Future<bool?> _confermaCivico() => showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      key: const Key('conferma_civico'),
      title: const Text(TestiEventi.civicoTitolo),
      content: const Text(TestiEventi.civicoTesto),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text(TestiEventi.civicoAnnulla),
        ),
        FilledButton(
          key: const Key('conferma_civico_si'),
          onPressed: () => Navigator.pop(c, true),
          child: const Text(TestiEventi.civicoConferma),
        ),
      ],
    ),
  );

  Future<void> _sposta(Punto punto, {String nome = ''}) async {
    final errore = await ref
        .read(ricercaLuogoProvider.notifier)
        .scegliPunto(widget.moduloId, punto);
    if (!mounted) return;
    setState(() => _erroreMappa = errore);
    if (errore == null && nome.isNotEmpty) {
      ref
          .read(moduloEventoProvider(widget.moduloId).notifier)
          .aggiorna(
            (b) => b.luogoNome.trim().isEmpty ? b.copia(luogoNome: nome) : b,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(moduloEventoProvider(widget.moduloId));
    final modulo = ref.read(moduloEventoProvider(widget.moduloId).notifier);
    final ricerca = ref.watch(ricercaLuogoProvider);
    final attivo = ref.watch(luogoAttivoProvider).value?.luogo;
    final errori = modulo.errori;
    final b = stato.bozza;
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final luogo = b.luogo;
    final centro = luogo ?? attivo?.puntoDiPartenza ?? _centroItalia;
    final zoom = luogo != null ? 15.0 : (attivo != null ? 11.0 : 5.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BannerAvvisoPubblico(colori: colori, tema: tema),
        const SizedBox(height: SpaziatureApp.m),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const Key('campo_cerca_luogo'),
                controller: _ricerca,
                textInputAction: TextInputAction.search,
                onSubmitted: (t) {
                  setState(() => _cercaPremuto = true);
                  ref.read(ricercaLuogoProvider.notifier).cerca(t);
                },
                decoration: const InputDecoration(
                  labelText: TestiEventi.cercaLuogo,
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(width: SpaziatureApp.s),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: FilledButton(
                key: const Key('pulsante_cerca_luogo'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(
                    SpaziatureApp.areaMinima,
                    SpaziatureApp.altezzaPulsante,
                  ),
                ),
                onPressed: ricerca.cercando
                    ? null
                    : () {
                        setState(() => _cercaPremuto = true);
                        ref
                            .read(ricercaLuogoProvider.notifier)
                            .cerca(_ricerca.text);
                      },
                child: const Text(TestiEventi.cerca),
              ),
            ),
          ],
        ),
        if (ricerca.cercando)
          const Padding(
            padding: EdgeInsets.only(top: SpaziatureApp.s),
            child: LinearProgressIndicator(),
          ),
        if (_cercaPremuto && ricerca.errore != null)
          _Avviso(
            chiave: const Key('ricerca_errore'),
            testo: TestiEventi.erroreRicercaLuogo,
            errore: true,
          ),
        if (ricerca.nessunRisultato)
          const _Avviso(
            chiave: Key('ricerca_nessuno'),
            testo: TestiEventi.nessunLuogo,
          ),
        for (final r in ricerca.risultati)
          ListTile(
            key: Key('risultato_${r.punto.latitudine}_${r.punto.longitudine}'),
            minVerticalPadding: SpaziatureApp.s,
            leading: const Icon(Icons.place_outlined),
            title: Text(
              r.nome.isNotEmpty
                  ? r.nome
                  : (r.indirizzo.isNotEmpty ? r.indirizzo : r.comune),
            ),
            subtitle: Text(
              [
                if (r.nome.isNotEmpty && r.indirizzo.isNotEmpty) r.indirizzo,
                if (r.comune.isNotEmpty) r.comune,
              ].join(' · '),
            ),
            onTap: () async {
              if (r.nome.isEmpty && r.indirizzo.isNotEmpty) {
                final ok = await _confermaCivico();
                if (ok != true || !mounted) return;
              }
              ref.read(ricercaLuogoProvider.notifier).svuota();
              await _sposta(r.punto, nome: r.nome);
            },
          ),
        const SizedBox(height: SpaziatureApp.m),
        MappaEventi(
          key: const Key('mappa_luogo'),
          centro: centro,
          zoom: zoom,
          altezza: 280,
          etichetta: TestiEventi.mappaSelezione,
          onTocco: _sposta,
          segnaposti: [
            if (luogo != null)
              SegnapostoEvento(
                id: 'scelto',
                punto: luogo,
                selezionato: true,
                etichetta: TestiEventi.luogoScelto,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: SpaziatureApp.s),
          child: Text(
            luogo == null
                ? TestiEventi.toccaMappa
                : (b.comune.isEmpty ? '' : b.comune),
            key: const Key('luogo_stato'),
            style: tema.textTheme.bodyMedium?.copyWith(
              color: colori.onSurfaceVariant,
            ),
          ),
        ),
        if (_erroreMappa == ErroreEventi.fuoriItalia)
          const _Avviso(
            chiave: Key('errore_fuori_italia'),
            testo: TestiEventi.fuoriItalia,
            errore: true,
          ),
        const SizedBox(height: SpaziatureApp.m),
        CampoTestoEvento(
          key: const Key('campo_luogo_nome'),
          etichetta: TestiEventi.campoLuogoNome,
          suggerimento: TestiEventi.luogoNomeSuggerimento,
          valore: b.luogoNome,
          massimo: CostantiEventi.luogoNomeMassimo,
          onCambia: (t) => modulo.aggiorna((x) => x.copia(luogoNome: t)),
          errore: erroreTesto(
            errori,
            CampoEvento.luogoNome,
            b.luogoNome,
            min: CostantiEventi.luogoNomeMinimo,
            max: CostantiEventi.luogoNomeMassimo,
          ),
        ),
        const SizedBox(height: SpaziatureApp.m),
        CampoTestoEvento(
          key: const Key('campo_indirizzo'),
          etichetta: TestiEventi.campoIndirizzo,
          valore: b.indirizzo,
          massimo: CostantiEventi.indirizzoMassimo,
          onCambia: (t) => modulo.aggiorna((x) => x.copia(indirizzo: t)),
          errore: erroreTesto(
            errori,
            CampoEvento.indirizzo,
            b.indirizzo,
            min: 0,
            max: CostantiEventi.indirizzoMassimo,
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        CheckboxListTile(
          key: const Key('conferma_pubblico'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: b.luogoPubblicoConfermato,
          onChanged: (v) => modulo.aggiorna(
            (x) => x.copia(luogoPubblicoConfermato: v ?? false),
          ),
          title: const Text(TestiEventi.confermoPubblico),
        ),
      ],
    );
  }
}

/// Avviso fisso sul luogo pubblico, sempre visibile nel passo Dove.
class BannerAvvisoPubblico extends StatelessWidget {
  const BannerAvvisoPubblico({
    super.key,
    required this.colori,
    required this.tema,
  });

  final ColorScheme colori;
  final ThemeData tema;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('avviso_luogo_pubblico'),
      padding: const EdgeInsets.all(SpaziatureApp.s + 4),
      decoration: BoxDecoration(
        color: colori.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        border: Border.all(color: colori.primary.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, size: 20, color: colori.primary),
          const SizedBox(width: SpaziatureApp.s + 2),
          Expanded(
            child: Text(
              TestiEventi.avvisoLuogoPubblico,
              style: tema.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _Avviso extends StatelessWidget {
  const _Avviso({
    required this.chiave,
    required this.testo,
    this.errore = false,
  });

  final Key chiave;
  final String testo;
  final bool errore;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.s),
      child: Semantics(
        liveRegion: true,
        child: Text(
          testo,
          key: chiave,
          style: tema.textTheme.bodyMedium?.copyWith(
            color: errore ? tema.colorScheme.error : null,
          ),
        ),
      ),
    );
  }
}
