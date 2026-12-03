// Test del repository utenti con un Firestore finto (nessuna rete).
//
// Le classi di cloud_firestore sono marcate @sealed per avvisare chi le
// implementa nel codice dell'app; nei test usiamo Fake (che risponde con
// noSuchMethod a tutto ciò che non serve), quindi l'avviso non ci riguarda.
// ignore_for_file: subtype_of_sealed_class, must_be_immutable

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/models/versioni_consensi.dart';
import 'package:popi/services/firestore_repository_utenti.dart';

class IstantaneaFinta extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  IstantaneaFinta(this._dati);
  final Map<String, dynamic>? _dati;

  @override
  bool get exists => _dati != null;

  @override
  Map<String, dynamic>? data() => _dati;
}

class DocumentoFinto extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  DocumentoFinto(this.percorso);
  final String percorso;

  Map<String, dynamic>? dati;
  Map<String, dynamic>? ultimoSet;
  Map<Object, Object?>? ultimoUpdate;
  Object? erroreGet;
  bool bloccaGet = false;
  final StreamController<DocumentSnapshot<Map<String, dynamic>>> flusso =
      StreamController.broadcast();

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? o]) async {
    if (bloccaGet) await Completer<void>().future;
    if (erroreGet != null) throw erroreGet!;
    return IstantaneaFinta(dati);
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    ultimoSet = data;
  }

  @override
  Future<void> update(Map<Object, Object?> data) async {
    ultimoUpdate = data;
  }

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => flusso.stream;
}

class CollezioneFinta extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  CollezioneFinta(this.nome, this.documenti);
  final String nome;
  final Map<String, DocumentoFinto> documenti;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      documenti.putIfAbsent('$nome/$path', () => DocumentoFinto('$nome/$path'));
}

class FirestoreFinto extends Fake implements FirebaseFirestore {
  final Map<String, DocumentoFinto> documenti = {};

  @override
  CollectionReference<Map<String, dynamic>> collection(String percorso) =>
      CollezioneFinta(percorso, documenti);
}

void main() {
  late FirestoreFinto db;
  late FirestoreRepositoryUtenti repository;

  setUp(() {
    db = FirestoreFinto();
    repository = FirestoreRepositoryUtenti(
      db,
      timeout: const Duration(milliseconds: 50),
    );
  });

  DocumentoFinto doc(String uid) =>
      db.collection(collezioneUtenti).doc(uid) as DocumentoFinto;

  group('mappe di scrittura', () {
    const ora = 'ORA-DEL-SERVER';

    test(
      'creazione: tutti gli 8 campi, date = ora del server, niente email',
      () {
        final dati = datiCreazioneUtente(ora);
        expect(dati.keys.toSet(), DocumentoUtente.campi.toSet());
        expect(dati[DocumentoUtente.campoMaggiorenne], true);
        expect(
          dati[DocumentoUtente.campoInformativaVersione],
          VersioniConsensi.informativa,
        );
        expect(
          dati[DocumentoUtente.campoTerminiVersione],
          VersioniConsensi.termini,
        );
        for (final campo in [
          DocumentoUtente.campoMaggiorenneDichiaratoIl,
          DocumentoUtente.campoInformativaAccettataIl,
          DocumentoUtente.campoTerminiAccettatiIl,
          DocumentoUtente.campoCreatoIl,
          DocumentoUtente.campoAggiornatoIl,
        ]) {
          expect(dati[campo], ora, reason: campo);
        }
        expect(dati.containsKey('email'), isFalse);
      },
    );

    test('aggiornamento: come la creazione ma senza creatoIl (R12)', () {
      final dati = datiAggiornamentoConsensi(ora);
      expect(dati.containsKey(DocumentoUtente.campoCreatoIl), isFalse);
      expect(dati.length, 7);
    });

    test('convertiDateDaFirestore trasforma i Timestamp in DateTime', () {
      final data = DateTime.utc(2026, 12, 2, 9);
      final convertiti = convertiDateDaFirestore({
        'creatoIl': Timestamp.fromDate(data),
        'maggiorenne': true,
      });
      expect(convertiti['creatoIl'], isA<DateTime>());
      expect((convertiti['creatoIl'] as DateTime).toUtc(), data);
      expect(convertiti['maggiorenne'], true);
    });
  });

  group('salvaConsensi', () {
    test('documento assente: lo crea con set', () async {
      await repository.salvaConsensi('A');
      expect(doc('A').ultimoSet?.keys.toSet(), DocumentoUtente.campi.toSet());
      expect(doc('A').ultimoUpdate, isNull);
      expect(
        doc('A').ultimoSet?[DocumentoUtente.campoCreatoIl],
        isA<FieldValue>(),
      );
    });

    test('documento esistente: lo aggiorna senza creatoIl', () async {
      doc('A').dati = {'maggiorenne': true};
      await repository.salvaConsensi('A');
      expect(doc('A').ultimoSet, isNull);
      expect(
        doc('A').ultimoUpdate?.containsKey(DocumentoUtente.campoCreatoIl),
        isFalse,
      );
    });

    test('errore di rete -> nessunaRete', () async {
      doc('A').erroreGet = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      await expectLater(
        repository.salvaConsensi('A'),
        throwsA(
          isA<EccezioneAccesso>().having(
            (e) => e.errore,
            'errore',
            ErroreAccesso.nessunaRete,
          ),
        ),
      );
    });

    test('nessuna risposta -> timeout -> nessunaRete', () async {
      doc('A').bloccaGet = true;
      await expectLater(
        repository.salvaConsensi('A'),
        throwsA(
          isA<EccezioneAccesso>().having(
            (e) => e.errore,
            'errore',
            ErroreAccesso.nessunaRete,
          ),
        ),
      );
    });
  });

  group('osservaDocumento', () {
    test(
      'emette null se assente e il documento convertito se presente',
      () async {
        final emessi = <DocumentoUtente?>[];
        final ascolto = repository.osservaDocumento('A').listen(emessi.add);
        final data = DateTime.utc(2026, 12, 2);
        doc('A').flusso
          ..add(IstantaneaFinta(null))
          ..add(
            IstantaneaFinta({
              'maggiorenne': true,
              'informativaVersione': VersioniConsensi.informativa,
              'terminiVersione': VersioniConsensi.termini,
              'creatoIl': Timestamp.fromDate(data),
            }),
          );
        await Future<void>.delayed(Duration.zero);
        expect(emessi.first, isNull);
        expect(emessi.last?.consensiCorrenti, isTrue);
        expect(emessi.last?.creatoIl?.toUtc(), data);
        await ascolto.cancel();
      },
    );

    test('gli errori arrivano come EccezioneAccesso', () async {
      final errori = <Object>[];
      final ascolto = repository
          .osservaDocumento('A')
          .listen((_) {}, onError: errori.add);
      doc('A').flusso.addError(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(errori.single, isA<EccezioneAccesso>());
      await ascolto.cancel();
    });
  });
}
