import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_sicurezza.dart';
import '../../../providers/sicurezza_provider.dart';
import '../../vicini/widgets/stati_elenco.dart';

/// Banner del proprio profilo sospeso (sicurezza.md §3.6): compare solo se
/// `profiloSospesoProvider` è vero. Fisso in Home, Messaggi e Il mio profilo.
class BannerSospeso extends ConsumerWidget {
  const BannerSospeso({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(profiloSospesoProvider)) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      container: true,
      child: BannerInfo(
        icona: Icons.pause_circle_outline,
        testo: TestiSicurezza.sospeso,
      ),
    );
  }
}
