import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/models/zona.dart';
import 'package:popi/providers/foto_provider.dart';
import 'package:popi/providers/modifica_profilo_provider.dart';
import 'package:popi/providers/onboarding_provider.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';
import 'package:popi/providers/zona_provider.dart';
import 'package:popi/services/servizio_foto.dart';
import 'package:popi/services/servizio_geocodifica.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/services/servizio_posizione.dart';

import 'finti_accesso.dart';
import 'finti_profilo.dart';

const _uid = 'u';
const _utente = UtenteAuth(uid: _uid, email: 'a@b.it', emailVerificata: true);

void main() {
  late ServizioAccessoFinto accesso;
  late RepositoryUtentiFinto utenti;
  late RepositoryProfiliFinto profili;
  late ServizioPosizioneFinto posizione;
  late ServizioGeocodificaFinto geocodifica;
  late SelettoreImmaginiFinto selettore;
  late DateTime adesso;
  late ProviderContainer container;

  ProviderContainer crea() => ProviderContainer.test(overrides: [
        servizioAccessoProvider.overrideWithValue(accesso),
        repositoryUtentiProvider.overrideWithValue(utenti),
        repositoryProfiliProvider.overrideWithValue(profili),
        servizioPosizioneProvider.overrideWithValue(posizione),
        servizioGeocodificaProvider.overrideWithValue(geocodifica),
        selettoreImmaginiProvider.overrideWithValue(selettore),
        servizioFotoProvider.overrideWith(
            (ref) => ServizioFoto(selettore, elabora: (b) async => b)),
        orologioProvider.overrideWithValue(() => adesso),
      ]);

  setUp(() {
    accesso = ServizioAccessoFinto(utenteIniziale: _utente);
    utenti = RepositoryUtentiFinto()..imposta(_uid, documentoCorrente());
    profili = RepositoryProfiliFinto();
    posizione = ServizioPosizioneFinto();
    geocodifica = ServizioGeocodificaFinto();
    selettore = SelettoreImmaginiFinto();
    adesso = DateTime.utc(2026, 12, 2, 12);
    container = crea();
  });

  void tieniVivo(ProviderListenable<Object?> p) => container.listen(p, (_, _) {});
  Future<void> giri() async {
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
  }

  group('onboarding (§3.6)', () {
    Future<void> preparaBozza({Uint8List? foto, bool manuale = false}) async {
      tieniVivo(statoAccessoProvider);
      tieniVivo(bozzaOnboardingProvider);
      tieniVivo(completamentoProfiloProvider);
      await giri();
      expect(container.read(statoAccessoProvider).fase,
          FaseAccesso.profiloDaCompletare);
      final b = container.read(bozzaOnboardingProvider.notifier)
        ..impostaNome('  Gian   Luca ')
        ..impostaZona(Zona(
          citta: 'Milano',
          quartiere: manuale ? null : 'Brera',
          paese: 'IT',
          geohash: 'u0nd9',
          origine: manuale ? OrigineZona.manuale : OrigineZona.posizione,
        ))
        ..alternaInteresse('bici');
      if (foto != null) b.impostaFoto(foto);
    }

    test('CP5: completa crea il profilo, cittaManuale e passa a S5', () async {
      await preparaBozza();
      final ok = await container
          .read(completamentoProfiloProvider.notifier)
          .completa();
      expect(ok, isTrue);
      await giri();
      expect(profili.ultimaCreazione!['nomeVisualizzato'], 'Gian Luca');
      expect(profili.ultimaCreazione!['quartiere'], 'Brera');
      expect(profili.ultimaCittaManuale, isFalse);
      expect(container.read(statoAccessoProvider).fase, FaseAccesso.attivo);
    });

    test('CP15: zona a mano -> cittaManuale true e quartiere null', () async {
      await preparaBozza(manuale: true);
      await container.read(completamentoProfiloProvider.notifier).completa();
      expect(profili.ultimaCittaManuale, isTrue);
      expect(profili.ultimaCreazione!['quartiere'], isNull);
    });

    test('CP6: doppio tocco -> una sola scrittura', () async {
      await preparaBozza();
      profili.attesa = Completer<void>();
      final n = container.read(completamentoProfiloProvider.notifier);
      final primo = n.completa();
      expect(await n.completa(), isFalse);
      expect(container.read(completamentoProfiloProvider).inCorso, isTrue);
      profili.attesa!.complete();
      expect(await primo, isTrue);
      expect(profili.chiamate.where((c) => c == 'creaProfilo'), hasLength(1));
    });

    test('CP7: senza rete errore nessunaRete, poi riesce senza reinserire i dati', () async {
      await preparaBozza();
      profili.prossimiErrori['creaProfilo'] = ErroreProfilo.nessunaRete;
      final n = container.read(completamentoProfiloProvider.notifier);
      expect(await n.completa(), isFalse);
      expect(container.read(completamentoProfiloProvider).errore,
          ErroreProfilo.nessunaRete);
      expect(container.read(bozzaOnboardingProvider).nome, '  Gian   Luca ');
      expect(await n.completa(), isTrue);
    });

    test('CP23: caricamento foto fallito, poi "Continua senza foto"', () async {
      await preparaBozza(foto: Uint8List.fromList([1, 2, 3]));
      profili.prossimiErrori['caricaFoto'] = ErroreProfilo.nessunaRete;
      final n = container.read(completamentoProfiloProvider.notifier);
      expect(await n.completa(), isFalse);
      expect(container.read(completamentoProfiloProvider).errore,
          ErroreProfilo.caricamentoFotoFallito);
      expect(await n.completa(senzaFoto: true), isTrue);
      expect(profili.ultimaCreazione!['fotoAggiornataIl'], isNull);
    });

    test('foto già caricata riusata al nuovo tentativo (un solo upload)', () async {
      await preparaBozza(foto: Uint8List.fromList([1, 2, 3]));
      profili.prossimiErrori['creaProfilo'] = ErroreProfilo.sconosciuto;
      final n = container.read(completamentoProfiloProvider.notifier);
      expect(await n.completa(), isFalse);
      expect(await n.completa(), isTrue);
      expect(profili.chiamate.where((c) => c == 'caricaFoto'), hasLength(1));
      expect(profili.ultimaCreazione!['fotoAggiornataIl'], 'ORA');
    });

    test('bozza non valida: nessuna chiamata al repository', () async {
      tieniVivo(bozzaOnboardingProvider);
      expect(
          await container.read(completamentoProfiloProvider.notifier).completa(),
          isFalse);
      expect(profili.chiamate, isEmpty);
    });
  });

  group('zona (§3.2, §3.3)', () {
    test('CP10: nessuna lettura né richiesta finché non si chiama leggi()', () async {
      posizione.permesso = PermessoPosizione.daChiedere;
      tieniVivo(letturaZonaProvider);
      tieniVivo(statoAccessoProvider);
      await giri();
      expect(posizione.richiestePermesso, 0);
      expect(posizione.letture, 0);
      final zona = await container.read(letturaZonaProvider.notifier).leggi();
      expect(zona!.geohash, 'u0nd9');
      expect(posizione.richiestePermesso, 1);
      expect(posizione.letture, 1);
    });

    test('permesso negato per sempre -> errore nello stato, zona null', () async {
      posizione.permesso = PermessoPosizione.negatoPerSempre;
      tieniVivo(letturaZonaProvider);
      expect(await container.read(letturaZonaProvider.notifier).leggi(), isNull);
      expect(container.read(letturaZonaProvider).errore,
          ErroreProfilo.permessoPosizioneNegatoPerSempre);
      await container.read(letturaZonaProvider.notifier).apriImpostazioniApp();
      expect(posizione.impostazioniApp, 1);
    });

    test('ricerca: attende 500 ms e almeno 2 caratteri, ignora le risposte vecchie', () {
      fakeAsync((tempo) {
        final c = crea();
        c.listen(ricercaCittaProvider, (_, _) {});
        final n = c.read(ricercaCittaProvider.notifier);
        n.aggiornaTesto('M');
        tempo.elapse(const Duration(seconds: 1));
        expect(geocodifica.testiCercati, isEmpty);
        n.aggiornaTesto('Mi');
        tempo.elapse(const Duration(milliseconds: 300));
        n.aggiornaTesto('Mil');
        tempo.elapse(const Duration(milliseconds: 499));
        expect(geocodifica.testiCercati, isEmpty);
        tempo.elapse(const Duration(milliseconds: 2));
        tempo.flushMicrotasks();
        expect(geocodifica.testiCercati, ['Mil']);
        final stato = c.read(ricercaCittaProvider);
        expect(stato.cercato, isTrue);
        expect(stato.risultati.single.citta, 'Milano');
        c.dispose();
      });
    });

    test('ricerca senza risultati -> nessunRisultato', () {
      fakeAsync((tempo) {
        geocodifica.risultatiDiretti = [
          const LuogoGeocodificato(citta: 'Nizza', paese: 'FR', punto: Punto(43.7, 7.2)),
        ];
        final c = crea();
        c.listen(ricercaCittaProvider, (_, _) {});
        c.read(ricercaCittaProvider.notifier).aggiornaTesto('Nizza');
        tempo.elapse(const Duration(seconds: 1));
        tempo.flushMicrotasks();
        expect(c.read(ricercaCittaProvider).nessunRisultato, isTrue);
        c.dispose();
      });
    });
  });

  test('scelta foto: errore permesso nello stato', () async {
    selettore.errore = ErroreProfilo.permessoFotoNegato;
    tieniVivo(sceltaFotoProvider);
    expect(
        await container.read(sceltaFotoProvider.notifier).scegli(SorgenteFoto.galleria),
        isNull);
    expect(container.read(sceltaFotoProvider).errore,
        ErroreProfilo.permessoFotoNegato);
  });

  group('modifica (§3.8)', () {
    Future<ModificaProfiloNotifier> apri({
      DateTime? identitaCambiataIl,
      DateTime? aggiornatoIl,
      bool cittaManuale = false,
      DateTime? foto,
    }) async {
      profili.imposta(
          _uid,
          profiloCompleto(
            identitaCambiataIl: identitaCambiataIl,
            aggiornatoIl: aggiornatoIl,
            fotoAggiornataIl: foto,
          ));
      utenti.imposta(_uid, documentoCorrente());
      if (cittaManuale) profili.cittaManuale[_uid] = true;
      tieniVivo(statoAccessoProvider);
      tieniVivo(profiloUtenteProvider);
      tieniVivo(modificaProfiloProvider);
      await giri();
      expect(container.read(modificaProfiloProvider).caricato, isTrue);
      return container.read(modificaProfiloProvider.notifier);
    }

    test('CP27: niente cambiato -> Salva disattivo; presentazione -> scrive solo quella', () async {
      final n = await apri();
      expect(container.read(modificaProfiloProvider).puoSalvare, isFalse);
      n.impostaPresentazione('Mi piace la bici');
      expect(container.read(modificaProfiloProvider).puoSalvare, isTrue);
      expect(await n.salva(), isTrue);
      expect(profili.ultimoAggiornamento,
          {'presentazione': 'Mi piace la bici', 'aggiornatoIl': 'ORA'});
      expect(profili.ultimaCittaManuale, isNull);
    });

    test('CP42: nome cambiato entro 24 ore -> bloccato; presentazione sì', () async {
      final n = await apri(identitaCambiataIl: DateTime.utc(2026, 12, 2, 1));
      final stato = container.read(modificaProfiloProvider);
      expect(stato.identitaModificabile, isFalse);
      expect(stato.identitaBloccataFinoA, DateTime.utc(2026, 12, 3, 1));
      n.impostaNome('Marco');
      expect(container.read(modificaProfiloProvider).puoSalvare, isFalse);
      expect(await n.salva(), isFalse);
      expect(container.read(modificaProfiloProvider).operazione.errore,
          ErroreProfilo.limiteCambioIdentita);
      n
        ..impostaNome('Luca')
        ..impostaPresentazione('Ciao');
      expect(await n.salva(), isTrue);
    });

    test('scritture a meno di 10 s -> scrittureRavvicinate senza chiamare il repository', () async {
      final n = await apri(aggiornatoIl: adesso.subtract(const Duration(seconds: 5)));
      n.impostaVisibile(false);
      expect(await n.salva(), isFalse);
      expect(container.read(modificaProfiloProvider).operazione.errore,
          ErroreProfilo.scrittureRavvicinate);
      expect(profili.chiamate, isNot(contains('aggiornaProfilo')));
    });

    test('CP38: visibile spento si salva anche entro le 24 ore', () async {
      final n = await apri(identitaCambiataIl: DateTime.utc(2026, 12, 2, 1));
      n.impostaVisibile(false);
      expect(await n.salva(), isTrue);
      expect(profili.ultimoAggiornamento, {'visibile': false, 'aggiornatoIl': 'ORA'});
    });

    test('CP29: città a mano -> quartiere null e cittaManuale true', () async {
      final n = await apri();
      n.impostaZona(const Zona(
          citta: 'Roma', paese: 'IT', geohash: 'sr2yk', origine: OrigineZona.manuale));
      expect(await n.salva(), isTrue);
      expect(profili.ultimaCittaManuale, isTrue);
      expect(profili.ultimoAggiornamento!['quartiere'], isNull);
      expect(profili.ultimoAggiornamento!['identitaCambiataIl'], 'ORA');
    });

    test('CP22: rimuovi foto -> elimina il file e fotoAggiornataIl null', () async {
      final n = await apri(foto: DateTime.utc(2026, 11, 1));
      n.rimuoviFoto();
      expect(await n.salva(), isTrue);
      expect(profili.chiamate, contains('eliminaFoto'));
      expect(profili.ultimoAggiornamento!.containsKey('fotoAggiornataIl'), isTrue);
      expect(profili.ultimoAggiornamento!['fotoAggiornataIl'], isNull);
    });

    test('interruttore quartiere: spento e riacceso ripristina il quartiere', () async {
      final n = await apri();
      n.impostaMostraQuartiere(false);
      expect(container.read(modificaProfiloProvider).bozza.quartiereDaSalvare, isNull);
      n.impostaMostraQuartiere(true);
      expect(container.read(modificaProfiloProvider).bozza.quartiereDaSalvare, 'Brera');
      expect(container.read(modificaProfiloProvider).cambiato, isFalse);
    });
  });
}
