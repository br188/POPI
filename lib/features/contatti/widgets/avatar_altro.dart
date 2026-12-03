import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/profilo.dart';
import '../../../providers/profilo_provider.dart';
import '../../profilo/widgets/avatar_profilo.dart';

/// Foto o iniziale di un altro papà a partire dal suo profilo letto con
/// `profiloPapaProvider`. Profilo non disponibile o in lettura: iniziale
/// neutra "?", mai una foto.
class AvatarAltro extends ConsumerWidget {
  const AvatarAltro({
    super.key,
    required this.uid,
    required this.profilo,
    this.diametro = 48,
  });

  final String uid;
  final AsyncValue<Profilo?> profilo;
  final double diametro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = profilo.value;
    final url = p == null || p.fotoAggiornataIl == null
        ? null
        : ref
              .watch(
                urlFotoProfiloProvider((
                  uid: uid,
                  fotoAggiornataIl: p.fotoAggiornataIl,
                )),
              )
              .value;
    return AvatarProfilo(
      nome: p?.nomeVisualizzato ?? '',
      urlFoto: url,
      diametro: diametro,
    );
  }
}
