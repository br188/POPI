import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_eventi.dart';
import '../../../core/testi/testi_sicurezza.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/costanti_contatti.dart';
import '../../../models/costanti_eventi.dart';
import '../../../models/errore_eventi.dart';
import '../../../models/evento.dart';
import '../../../models/segnalazione.dart';
import '../../../providers/eventi_provider.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import '../../sicurezza/widgets/dialoghi_sicurezza.dart';

/// Foglio di conferma di "Partecipa" (§3.5): data, luogo e promemoria sul
/// luogo pubblico. `true` = "Partecipo".
Future<bool> confermaPartecipazione(BuildContext context, Evento e) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) {
      final tema = Theme.of(c);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SpaziatureApp.margineSchermata,
          0,
          SpaziatureApp.margineSchermata,
          SpaziatureApp.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(e.titolo, style: tema.textTheme.titleLarge),
            ),
            const SizedBox(height: SpaziatureApp.s),
            Text(
              TestiEventi.quandoDettaglio(e.inizio, e.fine),
              style: tema.textTheme.bodyLarge,
            ),
            Text(
              TestiEventi.luogoComune(e),
              style: tema.textTheme.bodyLarge,
            ),
            const SizedBox(height: SpaziatureApp.m),
            Text(
              TestiEventi.confermaRicorda,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: SpaziatureApp.l),
            FilledButton(
              key: const Key('conferma_partecipo'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(
                  SpaziatureApp.altezzaPulsante,
                ),
              ),
              onPressed: () => Navigator.of(c).pop(true),
              child: const Text(TestiEventi.partecipo),
            ),
            TextButton(
              key: const Key('conferma_non_ora'),
              onPressed: () => Navigator.of(c).pop(false),
              child: const Text(TestiSicurezza.nonOra),
            ),
          ],
        ),
      );
    },
  );
  return ok == true;
}

/// Dialogo "Ti ritiri dall'evento?" (§3.5). `true` = "Non vengo più".
Future<bool> confermaRitiro(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text(TestiEventi.ritiroTitolo),
      content: const Text(TestiEventi.ritiroTesto),
      actions: [
        TextButton(
          key: const Key('ritiro_resta'),
          onPressed: () => Navigator.of(c).pop(false),
          child: const Text(TestiEventi.resta),
        ),
        FilledButton(
          key: const Key('ritiro_conferma'),
          onPressed: () => Navigator.of(c).pop(true),
          child: const Text(TestiEventi.nonVengoPiu),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Foglio "Annulla l'evento" con il motivo facoltativo (§3.6). Restituisce il
/// motivo (anche vuoto) se l'organizzatore conferma, `null` se resta.
Future<String?> chiediAnnullamento(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) => const _FoglioAnnulla(),
  );
}

class _FoglioAnnulla extends StatefulWidget {
  const _FoglioAnnulla();

  @override
  State<_FoglioAnnulla> createState() => _FoglioAnnullaState();
}

class _FoglioAnnullaState extends State<_FoglioAnnulla> {
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SpaziatureApp.margineSchermata,
          0,
          SpaziatureApp.margineSchermata,
          SpaziatureApp.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                TestiEventi.annullaEvento,
                style: tema.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: SpaziatureApp.s),
            Text(TestiEventi.annullaTesto, style: tema.textTheme.bodyMedium),
            const SizedBox(height: SpaziatureApp.m),
            TextField(
              key: const Key('annulla_motivo'),
              controller: _motivo,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [
                LengthLimitingTextInputFormatter(
                  CostantiEventi.motivoAnnullamentoMassimo,
                ),
              ],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: TestiEventi.motivoAnnullamento,
                hintText: TestiEventi.motivoSuggerimento,
                alignLabelWithHint: true,
                counterText: TestiEventi.contatore(
                  _motivo.text.length,
                  CostantiEventi.motivoAnnullamentoMassimo,
                ),
              ),
            ),
            const SizedBox(height: SpaziatureApp.l),
            FilledButton(
              key: const Key('annulla_conferma'),
              style: FilledButton.styleFrom(
                backgroundColor: colori.error,
                foregroundColor: colori.onError,
                minimumSize: const Size.fromHeight(
                  SpaziatureApp.altezzaPulsante,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(_motivo.text),
              child: const Text(TestiEventi.annullaEvento),
            ),
            TextButton(
              key: const Key('annulla_resta'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(TestiEventi.resta),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Segnala evento" (§7.4): motivi dedicati, nota facoltativa (obbligatoria
/// con "Altro"). Dopo l'invio: "Grazie, la controlleremo." e l'offerta di
/// bloccare l'organizzatore. Restituisce `true` se alla fine
/// l'organizzatore è stato bloccato.
Future<bool> segnalaEvento(
  BuildContext context,
  WidgetRef ref, {
  required String eventoId,
  required String organizzatore,
  required String nome,
}) async {
  final messaggero = ScaffoldMessenger.of(context);
  final inviata = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) => FoglioSegnalaEvento(eventoId: eventoId),
  );
  if (inviata != true) return false;
  messaggero
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text(TestiEventi.segnalaGrazie)));
  if (!context.mounted) return false;
  final blocca = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(TestiEventi.ancheBlocca(nome)),
      content: Text(TestiSicurezza.bloccaTesto(nome)),
      actions: [
        TextButton(
          key: const Key('segnala_evento_non_ora'),
          onPressed: () => Navigator.of(c).pop(false),
          child: const Text(TestiEventi.nonOra),
        ),
        FilledButton(
          key: const Key('segnala_evento_blocca'),
          onPressed: () => Navigator.of(c).pop(true),
          child: const Text(TestiEventi.blocca),
        ),
      ],
    ),
  );
  if (blocca != true || !context.mounted) return false;
  return bloccaConDialogo(
    context,
    ref,
    uid: organizzatore,
    nome: nome,
    conferma: false,
  );
}

class FoglioSegnalaEvento extends ConsumerStatefulWidget {
  const FoglioSegnalaEvento({super.key, required this.eventoId});

  final String eventoId;

  @override
  ConsumerState<FoglioSegnalaEvento> createState() =>
      _FoglioSegnalaEventoState();
}

class _FoglioSegnalaEventoState extends ConsumerState<FoglioSegnalaEvento> {
  final _nota = TextEditingController();
  MotivoSegnalazione? _motivo;
  ErroreEventi? _errore;
  bool _inCorso = false;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  bool get _notaMancante =>
      _motivo != null &&
      validaNotaSegnalazione(_nota.text.trim(), _motivo!) ==
          ErroreNotaSegnalazione.vuotaConAltro;

  bool get _puoInviare =>
      _motivo != null &&
      validaNotaSegnalazione(_nota.text.trim(), _motivo!) == null;

  Future<void> _invia() async {
    final motivo = _motivo;
    if (motivo == null || !_puoInviare || _inCorso) return;
    setState(() {
      _inCorso = true;
      _errore = null;
    });
    final errore = await ref
        .read(azioniEventoProvider(widget.eventoId).notifier)
        .segnala(motivo, _nota.text);
    if (!mounted) return;
    if (errore == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _inCorso = false;
        _errore = errore;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SpaziatureApp.margineSchermata,
          0,
          SpaziatureApp.margineSchermata,
          SpaziatureApp.l,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                TestiEventi.segnalaTitolo,
                style: tema.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: SpaziatureApp.s),
            for (final m in motiviSegnalazioneEvento)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: _motivo == m,
                button: true,
                label: TestiSicurezza.motivo(m),
                excludeSemantics: true,
                child: InkWell(
                  key: Key('segnala_motivo_${m.name}'),
                  onTap: _inCorso ? null : () => setState(() => _motivo = m),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: SpaziatureApp.areaMinima,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _motivo == m
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: _motivo == m
                              ? colori.primary
                              : colori.onSurfaceVariant,
                        ),
                        const SizedBox(width: SpaziatureApp.s + 4),
                        Expanded(
                          child: Text(
                            TestiSicurezza.motivo(m),
                            style: tema.textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: SpaziatureApp.s),
            TextField(
              key: const Key('segnala_nota'),
              controller: _nota,
              enabled: !_inCorso,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [
                LengthLimitingTextInputFormatter(CostantiSicurezza.notaMassima),
              ],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: _motivo?.richiedeNota == true
                    ? TestiEventi.segnalaNotaObbligatoria
                    : TestiEventi.segnalaNota,
                alignLabelWithHint: true,
                errorText: _notaMancante ? TestiEventi.segnalaNotaServe : null,
                counterText: TestiEventi.contatore(
                  _nota.text.length,
                  CostantiSicurezza.notaMassima,
                ),
              ),
            ),
            if (_errore != null)
              Padding(
                padding: const EdgeInsets.only(top: SpaziatureApp.s),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    TestiEventi.perErrore(_errore!),
                    key: const Key('segnala_evento_errore'),
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: colori.error,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: SpaziatureApp.m),
            PulsanteConIndicatore(
              chiave: const Key('segnala_invia'),
              etichetta: TestiEventi.segnalaInvia,
              inCorso: _inCorso,
              onPressed: _puoInviare ? _invia : null,
            ),
          ],
        ),
      ),
    );
  }
}
