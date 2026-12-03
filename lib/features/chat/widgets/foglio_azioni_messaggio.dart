import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_chat.dart';
import '../../../core/theme/spaziature_app.dart';

/// Azione scelta nel foglio di un messaggio.
enum AzioneMessaggio { copia, segnala }

/// Foglio della pressione lunga su un messaggio: "Copia" sempre,
/// "Segnala messaggio" solo per i messaggi ricevuti ([puoSegnalare]).
Future<AzioneMessaggio?> mostraAzioniMessaggio(
  BuildContext context, {
  required bool puoSegnalare,
}) {
  return showModalBottomSheet<AzioneMessaggio>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: SpaziatureApp.s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('messaggio_copia'),
              minTileHeight: SpaziatureApp.areaMinima,
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Copia'),
              onTap: () => Navigator.of(c).pop(AzioneMessaggio.copia),
            ),
            if (puoSegnalare)
              ListTile(
                key: const Key('messaggio_segnala'),
                minTileHeight: SpaziatureApp.areaMinima,
                leading: const Icon(Icons.flag_outlined),
                title: const Text(TestiChat.segnalaMessaggio),
                onTap: () => Navigator.of(c).pop(AzioneMessaggio.segnala),
              ),
          ],
        ),
      ),
    ),
  );
}
