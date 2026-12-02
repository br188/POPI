import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_contatti.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/costanti_contatti.dart';
import '../../../models/errore_contatti.dart';
import '../../../models/validatori_contatti_chat.dart';
import '../../../providers/contatti_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';

/// Foglio "Chiedi il contatto a Luca" (contatti.md §3.2).
///
/// Si chiude con `true` a richiesta inviata. Il saluto è facoltativo: il
/// pulsante è attivo anche con il campo vuoto, non lo è con un saluto non
/// valido (email, link, numeri lunghi).
class FoglioChiediContatto extends ConsumerStatefulWidget {
  const FoglioChiediContatto({
    super.key,
    required this.uid,
    required this.nome,
  });

  final String uid;
  final String nome;

  @override
  ConsumerState<FoglioChiediContatto> createState() => _FoglioState();
}

class _FoglioState extends ConsumerState<FoglioChiediContatto> {
  final _saluto = TextEditingController();
  ErroreContatti? _errore;

  @override
  void dispose() {
    _saluto.dispose();
    super.dispose();
  }

  ErroreSaluto? get _erroreSaluto => validaSaluto(pulisciSaluto(_saluto.text));

  Future<void> _invia() async {
    if (_erroreSaluto != null) return;
    setState(() => _errore = null);
    final errore = await ref
        .read(azioneContattoProvider(widget.uid).notifier)
        .chiedi(_saluto.text);
    if (!mounted) return;
    if (errore == null) {
      Navigator.of(context).pop(true);
      return;
    }
    if (errore == ErroreContatti.nonDisponibile ||
        errore == ErroreContatti.richiestaIncrociata ||
        errore == ErroreContatti.attesaInCorso) {
      // La scheda cambia da sola: si chiude il foglio e si spiega.
      Navigator.of(context).pop(false);
      return;
    }
    setState(() => _errore = errore);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final inCorso = ref.watch(
      azioneContattoProvider(widget.uid).select((s) => s.inCorso != null),
    );
    final lunghezza = _saluto.text.length;
    final pieno = lunghezza >= CostantiContatti.salutoMassimo;
    final erroreSaluto = _erroreSaluto;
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
                    TestiContatti.foglioTitolo(widget.nome),
                    style: tema.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: SpaziatureApp.m),
                TextField(
                  key: const Key('chiedi_saluto'),
                  controller: _saluto,
                  enabled: !inCorso,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      CostantiContatti.salutoMassimo,
                    ),
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: TestiContatti.salutoEtichetta,
                    hintText: TestiContatti.salutoSegnaposto,
                    hintMaxLines: 4,
                    alignLabelWithHint: true,
                    errorText: erroreSaluto == null
                        ? null
                        : TestiContatti.salutoVietato,
                    counter: Text(
                      TestiContatti.contatore(
                        lunghezza,
                        CostantiContatti.salutoMassimo,
                      ),
                      key: const Key('chiedi_contatore'),
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: pieno ? colori.error : colori.onSurfaceVariant,
                        fontWeight: pieno ? FontWeight.w700 : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: SpaziatureApp.s),
                Text(
                  TestiContatti.salutoNota(widget.nome),
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colori.onSurfaceVariant,
                  ),
                ),
                if (_errore != null) ...[
                  const SizedBox(height: SpaziatureApp.s + 4),
                  MessaggioAuth(
                    chiave: const Key('chiedi_errore'),
                    testo: TestiContatti.perErrore(
                      _errore!,
                      nomeAltro: widget.nome,
                    ),
                  ),
                ],
                const SizedBox(height: SpaziatureApp.m),
                PulsanteConIndicatore(
                  chiave: const Key('chiedi_invia'),
                  etichetta: TestiContatti.invia,
                  inCorso: inCorso,
                  onPressed: erroreSaluto == null ? _invia : null,
                ),
                const SizedBox(height: SpaziatureApp.s),
                TextButton(
                  key: const Key('chiedi_annulla'),
                  onPressed: inCorso
                      ? null
                      : () => Navigator.of(context).pop(null),
                  child: const Text(TestiContatti.annulla),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
