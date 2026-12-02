import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/papa_vicino.dart';
import '../../../providers/profilo_provider.dart';
import '../../profilo/widgets/avatar_profilo.dart';

/// Foto di un altro papà o, se manca o non si carica, l'iniziale del nome.
class AvatarPapa extends ConsumerWidget {
  const AvatarPapa({super.key, required this.papa, this.diametro = 56});

  final PapaVicino papa;
  final double diametro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = papa.profilo;
    final url = p.fotoAggiornataIl == null
        ? null
        : ref
              .watch(
                urlFotoProfiloProvider((
                  uid: papa.uid,
                  fotoAggiornataIl: p.fotoAggiornataIl,
                )),
              )
              .value;
    return AvatarProfilo(
      nome: p.nomeVisualizzato,
      urlFoto: url,
      diametro: diametro,
    );
  }
}
