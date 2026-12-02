import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../providers/profilo_provider.dart';
import '../../../providers/stato_accesso_provider.dart';

/// Cerchio con la foto o, in mancanza, l'iniziale del nome.
class AvatarProfilo extends StatelessWidget {
  const AvatarProfilo({
    super.key,
    required this.nome,
    this.byteFoto,
    this.urlFoto,
    this.diametro = 96,
  });

  final String nome;

  /// Anteprima di una foto appena scelta (ha la precedenza sull'URL).
  final Uint8List? byteFoto;
  final String? urlFoto;
  final double diametro;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    final pulito = nome.trim();
    final iniziale = pulito.isEmpty ? '?' : pulito.characters.first.toUpperCase();
    final segnaposto = Center(
      child: Text(
        iniziale,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: colori.onPrimary,
              fontSize: diametro * 0.42,
            ),
      ),
    );
    Widget? immagine;
    if (byteFoto != null) {
      immagine = Image.memory(byteFoto!, fit: BoxFit.cover);
    } else if (urlFoto != null) {
      immagine = Image.network(
        urlFoto!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => segnaposto,
      );
    }
    return Semantics(
      image: true,
      label: pulito.isEmpty ? 'Foto profilo' : 'Foto profilo di $pulito',
      excludeSemantics: true,
      child: Container(
        width: diametro,
        height: diametro,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: colori.primary, shape: BoxShape.circle),
        child: immagine ?? segnaposto,
      ),
    );
  }
}

/// Avatar dell'utente corrente: legge l'URL della foto dal provider.
class AvatarProfiloUtente extends ConsumerWidget {
  const AvatarProfiloUtente({
    super.key,
    required this.nome,
    required this.fotoAggiornataIl,
    this.diametro = 96,
  });

  final String nome;
  final DateTime? fotoAggiornataIl;
  final double diametro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(statoAccessoProvider.select((s) => s.uid));
    String? url;
    if (uid != null && fotoAggiornataIl != null) {
      // Errore o caricamento: resta l'iniziale del nome.
      url = ref
          .watch(urlFotoProfiloProvider(
              (uid: uid, fotoAggiornataIl: fotoAggiornataIl)))
          .value;
    }
    return AvatarProfilo(nome: nome, urlFoto: url, diametro: diametro);
  }
}
