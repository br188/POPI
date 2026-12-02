import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_sicurezza.dart';
import '../../../models/messaggio.dart';
import '../../../providers/sicurezza_provider.dart';
import 'foglio_segnalazione.dart';

/// Nome da mostrare: quello del profilo o, se manca, "Papà".
String nomeOSegnaposto(String? nome) {
  final n = nome?.trim() ?? '';
  return n.isEmpty ? TestiSicurezza.nomeSegnaposto : n;
}

/// Dialogo "Bloccare Luca?" e blocco (sicurezza.md §3.1).
///
/// Con [conferma] a `false` blocca senza dialogo (dopo l'offerta del foglio di
/// segnalazione). Restituisce `true` se il blocco è riuscito: il chiamante
/// torna alla schermata precedente. Esito e errori in snackbar.
Future<bool> bloccaConDialogo(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
  bool conferma = true,
}) async {
  final messaggero = ScaffoldMessenger.of(context);
  if (conferma) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(TestiSicurezza.bloccaTitolo(nome)),
        content: Text(TestiSicurezza.bloccaTesto(nome)),
        actions: [
          TextButton(
            key: const Key('blocca_annulla'),
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text(TestiSicurezza.annulla),
          ),
          TextButton(
            key: const Key('blocca_conferma'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(c).colorScheme.error,
            ),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text(TestiSicurezza.blocca),
          ),
        ],
      ),
    );
    if (ok != true) return false;
  }
  final errore = await ref
      .read(azioniSicurezzaProvider.notifier)
      .blocca(uid, nome);
  if (errore == null) {
    messaggero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(TestiSicurezza.haiBloccato(nome))));
    return true;
  }
  messaggero
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(TestiSicurezza.perErrore(errore))));
  return false;
}

/// Dialogo "Sbloccare Luca?" e sblocco (sicurezza.md §3.2).
Future<bool> sbloccaConDialogo(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
}) async {
  final messaggero = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(TestiSicurezza.sbloccaTitolo(nome)),
      content: const Text(TestiSicurezza.sbloccaTesto),
      actions: [
        TextButton(
          key: const Key('sblocca_annulla'),
          onPressed: () => Navigator.of(c).pop(false),
          child: const Text(TestiSicurezza.annulla),
        ),
        TextButton(
          key: const Key('sblocca_conferma'),
          onPressed: () => Navigator.of(c).pop(true),
          child: const Text(TestiSicurezza.sblocca),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  final errore = await ref.read(azioniSicurezzaProvider.notifier).sblocca(uid);
  messaggero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          errore == null
              ? TestiSicurezza.haiSbloccato(nome)
              : TestiSicurezza.perErrore(errore),
        ),
      ),
    );
  return errore == null;
}

/// Foglio di segnalazione di un papà (§3.3) o di un messaggio ricevuto
/// (§3.4, con [messaggio] e [chatId]) e, a invio riuscito, l'offerta di
/// blocco. Restituisce `true` se alla fine il papà è stato bloccato.
Future<bool> segnala(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
  String? chatId,
  Messaggio? messaggio,
}) async {
  final messaggero = ScaffoldMessenger.of(context);
  final inviata = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) => FoglioSegnalazione(
      uid: uid,
      nome: nome,
      chatId: chatId,
      messaggio: messaggio,
    ),
  );
  if (inviata != true) return false;
  messaggero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text(TestiSicurezza.segnalazioneInviata)),
    );
  // Offerta di blocco, se non è già bloccato.
  final giaBloccato =
      ref.read(bloccatiProvider).value?.any((b) => b.bloccato == uid) ?? false;
  if (giaBloccato || !context.mounted) return false;
  final blocca = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => _OffertaBlocco(nome: nome),
  );
  if (blocca != true || !context.mounted) return false;
  return bloccaConDialogo(context, ref, uid: uid, nome: nome, conferma: false);
}

class _OffertaBlocco extends StatelessWidget {
  const _OffertaBlocco({required this.nome});

  final String nome;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                TestiSicurezza.ancheBloccaTitolo(nome),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              TestiSicurezza.bloccaTesto(nome),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('offerta_blocca'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(TestiSicurezza.blocca),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('offerta_non_ora'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(TestiSicurezza.nonOra),
            ),
          ],
        ),
      ),
    );
  }
}
