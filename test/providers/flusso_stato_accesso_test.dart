import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/providers/flusso_stato_accesso.dart';

import 'finti_accesso.dart';

void main() {
  const daVerificare =
      UtenteAuth(uid: 'u', email: 'a@b.it', emailVerificata: false);
  const verificato =
      UtenteAuth(uid: 'u', email: 'a@b.it', emailVerificata: true);

  late StreamController<UtenteAuth?> utenti;
  late StreamController<DocumentoUtente?> documento;
  late List<StatoAccesso> emessi;
  late StreamSubscription<StatoAccesso> ascolto;

  void avvia({Duration attesa = attesaMassimaStatoAccesso}) {
    utenti = StreamController<UtenteAuth?>();
    documento = StreamController<DocumentoUtente?>.broadcast();
    emessi = [];
    ascolto = flussoStatoAccesso(
      utenti: utenti.stream,
      documento: (_) => documento.stream,
      attesaMassima: attesa,
    ).listen(emessi.add);
  }

  List<FaseAccesso> fasi() => emessi.map((s) => s.fase).toList();

  test('S0 poi S1 quando nessuno è autenticato', () {
    fakeAsync((tempo) {
      avvia();
      utenti.add(null);
      tempo.flushMicrotasks();
      expect(fasi(), [FaseAccesso.caricamento, FaseAccesso.ospite]);
      ascolto.cancel();
    });
  });

  test('S2 con email non verificata, senza leggere il documento', () {
    fakeAsync((tempo) {
      avvia();
      utenti.add(daVerificare);
      tempo.flushMicrotasks();
      expect(fasi().last, FaseAccesso.daVerificare);
      expect(emessi.last.email, 'a@b.it');
      ascolto.cancel();
    });
  });

  test('verificata: S3 senza documento, poi S4 quando i consensi arrivano', () {
    fakeAsync((tempo) {
      avvia();
      utenti.add(verificato);
      tempo.flushMicrotasks();
      // In attesa del documento non si emette nulla di nuovo.
      expect(fasi(), [FaseAccesso.caricamento]);
      documento.add(null);
      tempo.flushMicrotasks();
      expect(fasi().last, FaseAccesso.senzaConsensi);
      documento.add(documentoCorrente());
      tempo.flushMicrotasks();
      expect(fasi().last, FaseAccesso.attivo);
      ascolto.cancel();
    });
  });

  test('versione vecchia dell\'informativa -> S3', () {
    fakeAsync((tempo) {
      avvia();
      utenti.add(verificato);
      tempo.flushMicrotasks();
      documento.add(documentoCorrente(informativa: '2025-vecchia'));
      tempo.flushMicrotasks();
      expect(fasi().last, FaseAccesso.senzaConsensi);
      ascolto.cancel();
    });
  });

  test('uscita: da S4 a S1', () {
    fakeAsync((tempo) {
      avvia();
      utenti.add(verificato);
      documento.add(documentoCorrente());
      tempo.flushMicrotasks();
      utenti.add(null);
      tempo.flushMicrotasks();
      expect(fasi().last, FaseAccesso.ospite);
      ascolto.cancel();
    });
  });

  test('dopo 10 secondi senza risposta: S0 con nessunaRete, poi recupera', () {
    fakeAsync((tempo) {
      avvia();
      tempo.elapse(const Duration(seconds: 9));
      expect(emessi.last.errore, isNull);
      tempo.elapse(const Duration(seconds: 2));
      expect(emessi.last, const StatoAccesso.caricamento(
        errore: ErroreAccesso.nessunaRete,
      ));
      utenti.add(null);
      tempo.flushMicrotasks();
      expect(fasi().last, FaseAccesso.ospite);
      ascolto.cancel();
    });
  });

  test('errore nel flusso del documento -> S0 con l\'errore tradotto', () {
    fakeAsync((tempo) {
      avvia();
      utenti.add(verificato);
      tempo.flushMicrotasks();
      documento.addError(const EccezioneAccesso(ErroreAccesso.nessunaRete));
      tempo.flushMicrotasks();
      expect(emessi.last.fase, FaseAccesso.caricamento);
      expect(emessi.last.errore, ErroreAccesso.nessunaRete);
      ascolto.cancel();
    });
  });
}
