import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_auth.dart';
import '../../../core/theme/colori_app.dart';
import '../../../core/theme/spaziature_app.dart';

/// Logo POPI (direzione A): una P il cui occhiello e' un tetto, e il nome dell'app.
class LogoPopi extends StatelessWidget {
  const LogoPopi({super.key, this.grande = true});

  final bool grande;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    final dimensione = grande ? 72.0 : 48.0;
    return Semantics(
      label: TestiAuth.nomeApp,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: dimensione,
            height: dimensione,
            decoration: BoxDecoration(
              color: colori.primary,
              borderRadius: BorderRadius.circular(SpaziatureApp.raggio * 1.5),
            ),
            child: CustomPaint(
              painter: _PittoPainter(colori.onPrimary, ColoriApp.accento),
            ),
          ),
          const SizedBox(height: SpaziatureApp.s),
          Text(
            TestiAuth.nomeApp,
            style:
                (grande
                        ? Theme.of(context).textTheme.headlineMedium
                        : Theme.of(context).textTheme.titleLarge)
                    ?.copyWith(letterSpacing: 2),
          ),
        ],
      ),
    );
  }
}

/// Disegna la P-tetto: asta, occhiello a forma di casetta e un puntino ocra.
class _PittoPainter extends CustomPainter {
  _PittoPainter(this.colore, this.accento);

  final Color colore;
  final Color accento;

  @override
  void paint(Canvas canvas, Size size) {
    Offset p(double x, double y) => Offset(x * size.width, y * size.height);
    final tratto = Paint()
      ..color = colore
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final percorso = Path()
      ..moveTo(p(.33, .80).dx, p(.33, .80).dy)
      ..lineTo(p(.33, .36).dx, p(.33, .36).dy)
      ..lineTo(p(.54, .20).dx, p(.54, .20).dy)
      ..lineTo(p(.75, .36).dx, p(.75, .36).dy)
      ..lineTo(p(.75, .58).dx, p(.75, .58).dy)
      ..lineTo(p(.33, .58).dx, p(.33, .58).dy);
    canvas.drawPath(percorso, tratto);
    canvas.drawCircle(p(.54, .43), size.width * 0.05, Paint()..color = accento);
  }

  @override
  bool shouldRepaint(_PittoPainter vecchio) =>
      vecchio.colore != colore || vecchio.accento != accento;
}
