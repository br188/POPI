import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Struttura comune delle schermate di accesso: area sicura, scorrimento,
/// larghezza massima e margini. Evita overflow con testi ingranditi.
class SchermataAuth extends StatelessWidget {
  const SchermataAuth({
    super.key,
    required this.children,
    this.titoloBarra,
    this.mostraIndietro = false,
    this.centraVerticalmente = false,
  });

  /// Contenuto, dall'alto in basso.
  final List<Widget> children;

  /// Titolo nella barra superiore (se assente non c'è barra).
  final String? titoloBarra;

  /// Mostra la freccia "indietro" (la barra compare solo con [titoloBarra]
  /// oppure con [mostraIndietro]).
  final bool mostraIndietro;

  /// Centra il contenuto in verticale quando c'è spazio.
  final bool centraVerticalmente;

  @override
  Widget build(BuildContext context) {
    final conBarra = titoloBarra != null || mostraIndietro;
    return Scaffold(
      appBar: conBarra
          ? AppBar(
              title: titoloBarra == null ? null : Text(titoloBarra!),
              automaticallyImplyLeading: mostraIndietro,
            )
          : null,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, vincoli) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: SpaziatureApp.margineSchermata,
              vertical: SpaziatureApp.l,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: vincoli.maxHeight - 2 * SpaziatureApp.l,
              ),
              child: Align(
                alignment: centraVerticalmente
                    ? Alignment.center
                    : Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: SpaziatureApp.larghezzaMassima,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
