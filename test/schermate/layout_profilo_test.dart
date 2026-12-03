// CP35: schermate del profilo senza overflow a 360x640 dp, tema chiaro e
// scuro, testo al 130% e (prova da beta tester) al 200%.

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';

import 'aiuti_profilo.dart';

typedef _Preparazione = Future<AmbienteProfilo> Function(
  WidgetTester t,
  Vista v,
);

Profilo _profiloVecchio({bool visibile = true}) {
  final creato = DateTime.now().subtract(const Duration(days: 30));
  final base = profiloCompleto(
    adesso: creato,
    fotoAggiornataIl: creato,
    visibile: visibile,
  );
  return Profilo.fromMap(
    base.toMap()
      ..['presentazione'] =
          'Papà di due bambini, appassionato di calcio, bici e cucina. '
          'Cerco altri papà per uscire il sabato mattina.',
  );
}

Future<AmbienteProfilo> _onboarding(
  WidgetTester t,
  Vista v, {
  AmbienteProfilo? ambiente,
  int passo = 0,
}) async {
  final a = ambiente ?? AmbienteProfilo();
  await avviaProfilo(t, a, vista: v);
  if (passo >= 1) await passoNome(t, 'Gian Luca Maria Esposito Bianchi');
  if (passo >= 2) await passoInteressi(t);
  if (passo >= 3) {
    await tocca(t, 'figli_2');
    await tocca(t, 'fascia_3-5');
    await tocca(t, 'onboarding_avanti');
    await t.pumpAndSettle();
  }
  return a;
}

void main() {
  final schermate = <(String, _Preparazione)>[
    ('Onboarding passo 1 (nome e foto)', (t, v) => _onboarding(t, v)),
    (
      'Onboarding passo 2 (interessi, undicesimo)',
      (t, v) async {
        final a = await _onboarding(t, v, passo: 1);
        for (final c in [
          'calcio',
          'bici',
          'cucina',
          'musica',
          'viaggi',
          'cinema',
          'giochi',
          'natura',
          'sport',
          'libri',
          'tecnologia',
          'fotografia',
          'giardinaggio',
        ]) {
          if (chiave('interesse_$c').evaluate().isNotEmpty)
            await tocca(t, 'interesse_$c');
        }
        return a;
      },
    ),
    ('Onboarding passo 3 (figli)', (t, v) => _onboarding(t, v, passo: 2)),
    ('Onboarding passo 4 (anteprima)', (t, v) => _onboarding(t, v, passo: 3)),
    (
      'Onboarding passo 4 (errore di rete)',
      (t, v) async {
        final a = AmbienteProfilo();
        a.profili.prossimiErrori['creaProfilo'] = ErroreProfilo.nessunaRete;
        await _onboarding(t, v, ambiente: a, passo: 3);
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Onboarding passo 4 (foto non caricata)',
      (t, v) async {
        final a = AmbienteProfilo(
          selettore: SelettoreImmaginiFinto(byte: immagineDiProva()),
        );
        a.profili.prossimiErrori['caricaFoto'] =
            ErroreProfilo.caricamentoFotoFallito;
        await avviaProfilo(t, a, vista: v);
        await scegliFotoDaGalleria(t);
        await passoNome(t, 'Luca');
        await passoInteressi(t);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Il mio profilo',
      (t, v) async {
        final a = AmbienteProfilo();
        a.profili.imposta(utenteVerificato.uid, _profiloVecchio());
        await avviaProfilo(t, a, vista: v);
        await tocca(t, 'home_profilo');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Il mio profilo (nascosto)',
      (t, v) async {
        final a = AmbienteProfilo();
        a.profili.imposta(
          utenteVerificato.uid,
          _profiloVecchio(visibile: false),
        );
        await avviaProfilo(t, a, vista: v);
        await tocca(t, 'home_profilo');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Modifica profilo',
      (t, v) async {
        final a = AmbienteProfilo();
        a.profili.imposta(utenteVerificato.uid, _profiloVecchio());
        await avviaProfilo(t, a, vista: v);
        vaiA(t, '/profilo/modifica');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Modifica profilo (identità bloccata ed errore)',
      (t, v) async {
        final adesso = DateTime(2026, 12, 2, 12);
        final a = AmbienteProfilo(adesso: () => adesso);
        a.profili.imposta(
          utenteVerificato.uid,
          profiloCompleto(
            adesso: adesso.subtract(const Duration(days: 30)),
            identitaCambiataIl: adesso.subtract(const Duration(hours: 2)),
          ),
        );
        a.profili.prossimiErrori['aggiornaProfilo'] = ErroreProfilo.nessunaRete;
        await avviaProfilo(t, a, vista: v);
        vaiA(t, '/profilo/modifica');
        await t.pumpAndSettle();
        await scrivi(t, 'campo_presentazione', 'x');
        await tocca(t, 'modifica_salva');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Zona di casa (da Modifica profilo)',
      (t, v) async {
        final a = AmbienteProfilo();
        a.profili.imposta(utenteVerificato.uid, _profiloVecchio());
        await avviaProfilo(t, a, vista: v);
        vaiA(t, '/profilo/modifica');
        await t.pumpAndSettle();
        await tocca(t, 'modifica_zona_casa');
        await t.pumpAndSettle();
        return a;
      },
    ),
  ];

  for (final scala in [1.0, 1.3, 2.0]) {
    for (final scuro in [false, true]) {
      for (final s in schermate) {
        testWidgets(
          'CP35: ${s.$1} senza overflow a 360x640, testo ${(scala * 100).round()}%, tema ${scuro ? 'scuro' : 'chiaro'}',
          (t) async {
            await s.$2(t, Vista(testo: scala, scuro: scuro));
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  }
}
