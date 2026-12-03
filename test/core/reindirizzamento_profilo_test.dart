import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/router/percorsi.dart';
import 'package:popi/core/router/reindirizzamento.dart';
import 'package:popi/models/stato_accesso.dart';

StatoAccesso _stato(FaseAccesso fase) =>
    StatoAccesso(fase: fase, uid: 'u', email: 'a@b.it');

void main() {
  test('CP1: S4 -> ogni percorso interno porta a Onboarding', () {
    final s4 = _stato(FaseAccesso.profiloDaCompletare);
    for (final p in [
      Percorsi.home,
      Percorsi.profilo,
      Percorsi.profiloModifica,
      Percorsi.consensi,
      Percorsi.avvio,
    ]) {
      expect(reindirizzamento(s4, p), Percorsi.onboarding, reason: p);
    }
    for (final p in [
      Percorsi.onboarding,
      Percorsi.informativa,
      Percorsi.termini,
    ]) {
      expect(reindirizzamento(s4, p), isNull, reason: p);
    }
  });

  test('S5: Home, Il mio profilo e Modifica consentiti; Onboarding no', () {
    final s5 = _stato(FaseAccesso.attivo);
    for (final p in [
      Percorsi.home,
      Percorsi.profilo,
      Percorsi.profiloModifica,
    ]) {
      expect(reindirizzamento(s5, p), isNull, reason: p);
    }
    expect(reindirizzamento(s5, Percorsi.onboarding), Percorsi.home);
  });

  test('S3 non arriva né a Onboarding né a Profilo', () {
    final s3 = _stato(FaseAccesso.senzaConsensi);
    expect(reindirizzamento(s3, Percorsi.onboarding), Percorsi.consensi);
    expect(reindirizzamento(s3, Percorsi.profilo), Percorsi.consensi);
  });

  test('ogni fase ha consentiti e destinazione', () {
    for (final f in FaseAccesso.values) {
      expect(percorsiConsentiti.containsKey(f), isTrue, reason: f.name);
      expect(destinazione.containsKey(f), isTrue, reason: f.name);
    }
  });
}
