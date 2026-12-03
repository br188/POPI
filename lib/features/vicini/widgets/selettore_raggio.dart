import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/costanti_vicini.dart';

/// Controllo segmentato 5 / 10 / 25 km.
class SelettoreRaggio extends StatelessWidget {
  const SelettoreRaggio({
    super.key,
    required this.raggioKm,
    required this.onCambia,
  });

  final int raggioKm;
  final ValueChanged<int> onCambia;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: TestiVicini.raggio,
      child: SegmentedButton<int>(
        key: const Key('vicini_raggio'),
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(0, SpaziatureApp.areaMinima),
        ),
        segments: [
          for (final km in CostantiVicini.raggiAmmessiKm)
            ButtonSegment<int>(
              value: km,
              label: Text(TestiVicini.kmEtichetta(km)),
            ),
        ],
        selected: {raggioKm},
        onSelectionChanged: (s) => onCambia(s.first),
      ),
    );
  }
}
