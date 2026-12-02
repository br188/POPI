import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_sicurezza.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/costanti_contatti.dart';
import '../../../models/errore_sicurezza.dart';
import '../../../models/messaggio.dart';
import '../../../models/segnalazione.dart';
import '../../../providers/sicurezza_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';

/// Foglio "Perché vuoi segnalare Luca?" (sicurezza.md §3.3) e, con
/// [messaggio], "Perché vuoi segnalare questo messaggio?" (§3.4).
///
/// Si chiude con `true` a segnalazione inviata.
class FoglioSegnalazione extends ConsumerStatefulWidget {
  const FoglioSegnalazione({
    super.key,
    required this.uid,
    required this.nome,
    this.chatId,
    this.messaggio,
  });

  final String uid;
  final String nome;
  final String? chatId;
  final Messaggio? messaggio;

  @override
  ConsumerState<FoglioSegnalazione> createState() => _FoglioSegnalazioneState();
}

class _FoglioSegnalazioneState extends ConsumerState<FoglioSegnalazione> {
  final _nota = TextEditingController();
  MotivoSegnalazione? _motivo;
  ErroreSicurezza? _errore;

  bool get _perMessaggio => widget.messaggio != null;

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
    if (motivo == null || !_puoInviare) return;
    final azioni = ref.read(azioniSicurezzaProvider.notifier);
    setState(() => _errore = null);
    final errore = _perMessaggio
        ? await azioni.segnalaMessaggio(
            widget.chatId!,
            widget.messaggio!,
            motivo,
            _nota.text,
          )
        : await azioni.segnalaUtente(widget.uid, motivo, _nota.text);
    if (!mounted) return;
    if (errore == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _errore = errore);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final inCorso = ref.watch(
      azioniSicurezzaProvider.select((s) => s.inCorso != null),
    );
    final motivi = _perMessaggio
        ? motiviSegnalazioneMessaggio
        : motiviSegnalazioneUtente;
    final lunghezza = _nota.text.length;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SpaziatureApp.margineSchermata,
          0,
          SpaziatureApp.margineSchermata,
          SpaziatureApp.l,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SpaziatureApp.larghezzaMassima,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _perMessaggio
                        ? TestiSicurezza.segnalaMessaggioTitolo
                        : TestiSicurezza.segnalaTitolo(widget.nome),
                    style: tema.textTheme.titleLarge,
                  ),
                ),
                if (_perMessaggio) ...[
                  const SizedBox(height: SpaziatureApp.s),
                  Container(
                    key: const Key('segnala_citazione'),
                    padding: const EdgeInsets.all(SpaziatureApp.s + 4),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: colori.outline, width: 3),
                      ),
                    ),
                    child: Text(
                      widget.messaggio!.testo,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: colori.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: SpaziatureApp.s + 4),
                Container(
                  key: const Key('segnala_112'),
                  padding: const EdgeInsets.all(SpaziatureApp.s + 4),
                  decoration: BoxDecoration(
                    color: colori.error.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
                    border: Border.all(color: colori.error),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.call_outlined, color: colori.error),
                      const SizedBox(width: SpaziatureApp.s),
                      Expanded(
                        child: Text(
                          TestiSicurezza.riga112,
                          style: tema.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SpaziatureApp.s),
                Semantics(
                  container: true,
                  child: Column(
                    children: [
                      for (final m in motivi)
                        _VoceMotivo(
                          chiave: Key('segnala_motivo_${m.name}'),
                          testo: TestiSicurezza.motivo(m),
                          scelto: _motivo == m,
                          onTap: inCorso
                              ? null
                              : () => setState(() => _motivo = m),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: SpaziatureApp.s),
                TextField(
                  key: const Key('segnala_nota'),
                  controller: _nota,
                  enabled: !inCorso,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      CostantiSicurezza.notaMassima,
                    ),
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: _motivo?.richiedeNota == true
                        ? TestiSicurezza.notaEtichettaObbligatoria
                        : TestiSicurezza.notaEtichetta,
                    alignLabelWithHint: true,
                    errorText: _notaMancante
                        ? TestiSicurezza.notaObbligatoria
                        : null,
                    counterText: TestiSicurezza.contatore(
                      lunghezza,
                      CostantiSicurezza.notaMassima,
                    ),
                  ),
                ),
                const SizedBox(height: SpaziatureApp.s),
                Text(
                  _perMessaggio
                      ? TestiSicurezza.segnalaNotaMessaggio
                      : TestiSicurezza.segnalaNota(widget.nome),
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colori.onSurfaceVariant,
                  ),
                ),
                if (_errore != null) ...[
                  const SizedBox(height: SpaziatureApp.s + 4),
                  MessaggioAuth(
                    chiave: const Key('segnala_errore'),
                    testo: TestiSicurezza.perErrore(_errore!),
                  ),
                ],
                const SizedBox(height: SpaziatureApp.m),
                PulsanteConIndicatore(
                  chiave: const Key('segnala_invia'),
                  etichetta: TestiSicurezza.inviaSegnalazione,
                  inCorso: inCorso,
                  onPressed: _puoInviare ? _invia : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una voce a scelta singola (nessun `Radio` deprecato): riga alta almeno 48.
class _VoceMotivo extends StatelessWidget {
  const _VoceMotivo({
    required this.chiave,
    required this.testo,
    required this.scelto,
    required this.onTap,
  });

  final Key chiave;
  final String testo;
  final bool scelto;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: scelto,
      button: true,
      label: testo,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: chiave,
        onTap: onTap,
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SpaziatureApp.areaMinima,
          ),
          child: Row(
            children: [
              Icon(
                scelto ? Icons.radio_button_checked : Icons.radio_button_off,
                color: scelto ? colori.primary : colori.outline,
              ),
              const SizedBox(width: SpaziatureApp.s + 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: SpaziatureApp.s,
                  ),
                  child: Text(
                    testo,
                    style: Theme.of(context).textTheme.bodyLarge,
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
