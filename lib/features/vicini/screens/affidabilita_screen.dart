import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/affidabilita.dart';
import '../widgets/chip_livello.dart';

/// "Come funziona l'affidabilità" (`/affidabilita`, papa-vicini.md §3.3):
/// pagina solo testuale, nessun numero oltre alle soglie.
class AffidabilitaScreen extends StatelessWidget {
  const AffidabilitaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    Widget livello(LivelloAffidabilita l, String testo) => Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChipLivello(livello: l),
          const SizedBox(height: SpaziatureApp.xs),
          Text(testo, style: tema.textTheme.bodyLarge),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('affidabilita_indietro'),
          tooltip: TestiProfilo.indietro,
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Percorsi.home),
        ),
        title: Text(
          TestiVicini.affidabilitaTitolo,
          style: tema.textTheme.titleLarge,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SpaziatureApp.larghezzaMassima,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    TestiVicini.affidabilitaIntro,
                    style: tema.textTheme.bodyLarge,
                  ),
                  livello(
                    LivelloAffidabilita.nuovo,
                    TestiVicini.livelloNuovoTesto,
                  ),
                  livello(
                    LivelloAffidabilita.attivo,
                    TestiVicini.livelloAttivoTesto,
                  ),
                  const SizedBox(height: SpaziatureApp.l),
                  for (final nota in TestiVicini.affidabilitaNote)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SpaziatureApp.s),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              Icons.info_outline,
                              size: 18,
                              color: tema.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: SpaziatureApp.s),
                          Expanded(
                            child: Text(nota, style: tema.textTheme.bodyLarge),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
