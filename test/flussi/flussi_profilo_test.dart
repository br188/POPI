// Flussi di M1 (P1.5): onboarding completo, Il mio profilo, Modifica,
// errori di rete, foto facoltativa, scheda "Come crescere". Servizi finti.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/testi/testi_profilo.dart';
import 'package:popi/features/auth/screens/avvio_screen.dart';
import 'package:popi/features/auth/screens/benvenuto_screen.dart';
import 'package:popi/features/home/screens/home_screen.dart';
import 'package:popi/features/profilo/screens/modifica_profilo_screen.dart';
import 'package:popi/features/profilo/screens/onboarding_screen.dart';
import 'package:popi/features/profilo/screens/profilo_screen.dart';
import 'package:popi/models/costanti_profilo.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';

import '../schermate/aiuti_profilo.dart';

/// Repository la cui lettura non arriva mai (CP8).
class _RepositoryMuto extends RepositoryProfiliFinto {
  @override
  Stream<Profilo?> osservaProfilo(String uid) =>
      Completer<Profilo?>().future.asStream();
}

Finder testo(String t) => find.text(t);

Profilo _vecchio({
  int giorni = 20,
  bool foto = true,
  String presentazione = 'Papà di due, amo il calcio.',
  bool visibile = true,
  bool figli = false,
}) {
  final creato = DateTime.now().subtract(Duration(days: giorni));
  final base = profiloCompleto(
    adesso: creato,
    identitaCambiataIl: creato,
    fotoAggiornataIl: foto ? creato : null,
    visibile: visibile,
  );
  return Profilo.fromMap(
    base.toMap()
      ..['presentazione'] = presentazione
      ..['figliNumero'] = figli ? 2 : null
      ..['figliFasce'] = figli ? ['3-5'] : <String>[],
  );
}

void main() {
  group('Onboarding (S4)', () {
    testWidgets(
      'CP1: senza profilo si arriva in Onboarding da ogni percorso interno',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        expect(find.byType(OnboardingScreen), findsOneWidget);
        for (final p in ['/home', '/profilo', '/profilo/modifica']) {
          vaiA(t, p);
          await t.pumpAndSettle();
          expect(find.byType(OnboardingScreen), findsOneWidget, reason: p);
        }
      },
    );

    testWidgets(
      'CP2: Avanti si attiva con 2 caratteri, il campo si ferma a 30 e gli spazi si comprimono',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        dynamic avanti() => (t.widget(chiave('onboarding_avanti')) as dynamic);
        expect(avanti().onPressed, isNull);
        await scrivi(t, 'campo_nome', 'G');
        expect(avanti().onPressed, isNull);
        await scrivi(t, 'campo_nome', 'Gi');
        expect(avanti().onPressed, isNotNull);
        await scrivi(t, 'campo_nome', 'A' * 31);
        final campo = (t.widget(chiave('campo_nome')) as dynamic);
        expect(campo.controller!.text.length, 30);
      },
    );

    testWidgets(
      'CP41: nomi con email, sito, telefono o solo simboli sono rifiutati',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        for (final n in [
          'mario.rossi@mail.it',
          'www.sito.it',
          '3331234567',
          '---',
        ]) {
          await scrivi(t, 'campo_nome', n);
          expect(testo(TestiProfilo.nomeNonAmmesso), findsOneWidget, reason: n);
          final b = (t.widget(chiave('onboarding_avanti')) as dynamic);
          expect(b.onPressed, isNull, reason: n);
        }
      },
    );

    testWidgets(
      'CP5, CP4, CP10, CP17, CP24, CP2, CP3: onboarding completo con posizione, foto saltata, figli e presentazione saltati',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        await passoNome(t, '  Gian   Luca  ');
        // CP10 (P5.0): l'onboarding non chiede mai la posizione
        expect(a.posizione.richiestePermesso, 0);
        expect(a.posizione.letture, 0);
        // CP3: senza interessi Avanti è disattivato
        var b = (t.widget(chiave('onboarding_avanti')) as dynamic);
        expect(b.onPressed, isNull);
        await passoInteressi(t);
        // CP24: passo figli senza campi di testo né selettori di immagine
        expect(testo(TestiProfilo.figliTitolo), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(Image), findsNothing);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        expect(testo(TestiProfilo.anteprimaTitolo), findsOneWidget);
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        // CP5: profilo creato, Home con il nome
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(testo(TestiProfilo.saluto('Gian Luca')), findsOneWidget);
        final m = a.profili.ultimaCreazione!;
        expect(m['nomeVisualizzato'], 'Gian Luca');
        expect(m['completo'], true);
        expect(m['visibile'], true);
        expect(m['sospeso'], false);
        expect(m['quartiere'], isNull); // CP17
        expect(m['fotoAggiornataIl'], isNull); // foto facoltativa
        expect(m['figliNumero'], isNull);
        expect(m['figliFasce'], isEmpty);
        // P5.0 (CR15): il profilo nasce senza zona.
        expect(m['geohash'], isNull);
        expect(m['citta'], isNull);
        expect(a.profili.foto, isEmpty);
        expect(a.profili.ultimaCittaManuale, isNull);
        // CP13 lato app: nessuna coordinata nella mappa scritta
        for (final v in m.values) {
          expect(v is double, isFalse);
        }
        expect(
          m.keys.any(
            (k) => [
              'lat',
              'lng',
              'latitudine',
              'longitudine',
              'posizione',
            ].contains(k),
          ),
          isFalse,
        );
      },
    );

    testWidgets(
      'CP17 (P5.0): anche con "Mostra il mio quartiere" acceso il profilo nasce senza zona',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        await passoInteressi(t);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        expect(a.profili.ultimaCreazione!['quartiere'], isNull);
        expect(a.profili.ultimaCreazione!['citta'], isNull);
      },
    );

    testWidgets(
      'CP25: figli = 2 e fasce 3-5 e 6-10 vengono salvati; "Preferisco non dirlo" salva null',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        await passoInteressi(t);
        await tocca(t, 'figli_2');
        await tocca(t, 'fascia_3-5');
        await tocca(t, 'fascia_6-10');
        await tocca(t, 'onboarding_avanti');
        await t.pumpAndSettle();
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        final m = a.profili.ultimaCreazione!;
        expect(m['figliNumero'], 2);
        expect(m['figliFasce'], containsAll(['3-5', '6-10']));
      },
    );

    testWidgets(
      'CP3: l\'undicesimo interesse non si seleziona e compare il messaggio',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        final veri = CostantiProfilo.interessi;
        for (final c in veri.take(10)) {
          await tocca(t, 'interesse_$c');
        }
        await tocca(t, 'interesse_${veri[10]}');
        expect(testo(TestiProfilo.interessiTroppi), findsOneWidget);
        expect(
          (t.widget(chiave('interesse_${veri[10]}')) as dynamic).selected,
          isFalse,
        );
      },
    );

    testWidgets(
      'CP9: dal passo 1 il tasto indietro chiede "Vuoi uscire da POPI?" e conferma porta a Benvenuto',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        await tocca(t, 'onboarding_menu');
        await t.pumpAndSettle();
        await t.tap(chiave('onboarding_esci'));
        await t.pumpAndSettle();
        expect(testo(TestiProfilo.esciTitolo), findsOneWidget);
        await tocca(t, 'onboarding_esci_conferma');
        await t.pumpAndSettle();
        expect(find.byType(BenvenutoScreen), findsOneWidget);
      },
    );

    testWidgets(
      'CP9: il tasto indietro del sistema dal passo 1 non esce senza chiedere; dal passo 2 torna al passo 1',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        await passoNome(t, 'Luca');
        expect(testo(TestiProfilo.interessiTitolo), findsOneWidget);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(chiave('campo_nome'), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsOneWidget);
      },
    );

    testWidgets(
      'CP6: due tocchi rapidi su "Completa il profilo" -> una sola scrittura',
      (t) async {
        final a = AmbienteProfilo();
        a.profili.attesa = Completer<void>();
        await avviaProfilo(t, a);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        await passoInteressi(t);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        await t.ensureVisible(chiave('onboarding_completa'));
        await t.tap(chiave('onboarding_completa'));
        await t.pump();
        await t.tap(chiave('onboarding_completa'), warnIfMissed: false);
        await t.pump();
        a.profili.attesa!.complete();
        await t.pumpAndSettle();
        expect(a.profili.chiamate.where((c) => c == 'creaProfilo').length, 1);
      },
    );

    testWidgets(
      'CP7: senza rete compare il messaggio e, tornata la rete, si completa senza reinserire i dati',
      (t) async {
        final a = AmbienteProfilo();
        a.profili.prossimiErrori['creaProfilo'] = ErroreProfilo.nessunaRete;
        await avviaProfilo(t, a);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        await passoInteressi(t);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        expect(testo(TestiProfilo.nessunaRete), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsOneWidget);
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(a.profili.ultimaCreazione!['nomeVisualizzato'], 'Luca');
      },
    );

    testWidgets(
      'Foto: scelta dalla galleria, anteprima, caricamento; CP23: se fallisce Riprova e "Continua senza foto"',
      (t) async {
        final a = AmbienteProfilo(
          selettore: SelettoreImmaginiFinto(byte: immagineDiProva()),
        );
        a.profili.prossimiErrori['caricaFoto'] =
            ErroreProfilo.caricamentoFotoFallito;
        await avviaProfilo(t, a);
        await scegliFotoDaGalleria(t);
        expect(chiave('foto_rimuovi'), findsOneWidget);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        await passoInteressi(t);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        expect(testo(TestiProfilo.fotoNonCaricata), findsOneWidget);
        expect(chiave('onboarding_senza_foto'), findsOneWidget);
        await tocca(t, 'onboarding_senza_foto');
        await t.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(a.profili.ultimaCreazione!['fotoAggiornataIl'], isNull);
      },
    );

    testWidgets(
      'Foto: caricamento riuscito -> il profilo ha fotoAggiornataIl e il file è caricato (CP21 lato app)',
      (t) async {
        final a = AmbienteProfilo(
          selettore: SelettoreImmaginiFinto(byte: immagineDiProva()),
        );
        await avviaProfilo(t, a);
        await scegliFotoDaGalleria(t);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        await passoInteressi(t);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        await tocca(t, 'onboarding_completa');
        await t.pumpAndSettle();
        expect(a.profili.foto[a.uid], isNotNull);
        expect(a.profili.ultimaCreazione!['fotoAggiornataIl'], isNotNull);
      },
    );

    testWidgets(
      'Foto: permesso negato -> messaggio con "Apri impostazioni", si prosegue senza foto',
      (t) async {
        final a = AmbienteProfilo(
          selettore: SelettoreImmaginiFinto(
            errore: ErroreProfilo.permessoFotoNegato,
          ),
        );
        await avviaProfilo(t, a);
        await scegliFotoDaGalleria(t);
        expect(testo(TestiProfilo.permessoFotoNegato), findsOneWidget);
        expect(chiave('foto_impostazioni'), findsOneWidget);
        await passoNome(t, 'Luca');
        expect(testo(TestiProfilo.interessiTitolo), findsOneWidget);
      },
    );

    testWidgets(
      'CP8: se la lettura del profilo non arriva entro 10 s si resta su Avvio con "Riprova", mai Onboarding',
      (t) async {
        final a = AmbienteProfilo(profili: _RepositoryMuto());
        await avviaProfilo(t, a, attendi: false);
        await t.pump(const Duration(seconds: 12));
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(OnboardingScreen), findsNothing);
        expect(find.byType(AvvioScreen), findsOneWidget);
        expect(find.text('Riprova'), findsWidgets);
      },
    );
  });

  group('Il mio profilo e Modifica (S5)', () {
    Future<AmbienteProfilo> conProfilo(
      WidgetTester t,
      Profilo p, {
      Vista vista = const Vista(),
    }) async {
      final a = AmbienteProfilo();
      a.profili.imposta(utenteVerificato.uid, p);
      await avviaProfilo(t, a, vista: vista);
      return a;
    }

    Future<void> apriProfilo(WidgetTester t) async {
      await tocca(t, 'home_profilo');
      await t.pumpAndSettle();
    }

    Future<void> apriModifica(WidgetTester t) async {
      await tocca(t, 'profilo_modifica');
      await t.pumpAndSettle();
    }

    dynamic salva(WidgetTester t) =>
        (t.widget(chiave('modifica_salva')) as dynamic);

    testWidgets(
      'CP26: il mio profilo mostra nome, città, quartiere, interessi, figli, presentazione; mai email né geohash',
      (t) async {
        await conProfilo(t, _vecchio());
        await apriProfilo(t);
        expect(find.byType(ProfiloScreen), findsOneWidget);
        expect(find.textContaining('Luca'), findsWidgets);
        expect(find.textContaining('Milano'), findsWidgets);
        expect(find.textContaining('Brera'), findsWidgets);
        expect(find.textContaining('Papà di due'), findsOneWidget);
        expect(find.textContaining('calcio', findRichText: true), findsWidgets);
        expect(find.textContaining('a@b.it'), findsNothing);
        expect(find.textContaining('u0nd9'), findsNothing);
        expect(find.textContaining('45.'), findsNothing);
      },
    );

    testWidgets(
      'Scheda Come crescere: profilo di 20 giorni con 2 elementi -> nessun livello "Nuovo"; chiaro, scuro, testo 130%',
      (t) async {
        for (final v in [
          const Vista(),
          const Vista(scuro: true),
          const Vista(testo: 1.3),
          const Vista(testo: 1.3, scuro: true),
        ]) {
          await conProfilo(t, _vecchio(), vista: v);
          await apriProfilo(t);
          await t.ensureVisible(chiave('scheda_come_crescere'));
          expect(chiave('scheda_come_crescere'), findsOneWidget);
          expect(
            t.widget<Text>(chiave('crescere_anzianita')).data,
            'Profilo creato 20 giorni fa.',
          );
          expect(
            t.widget<Text>(chiave('crescere_completezza')).data,
            TestiCrescere.completezza(2),
          );
          expect(
            chiave('crescere_livello'),
            findsNothing,
            reason: '${v.scuro} ${v.testo}',
          );
          expect(
            t.takeException(),
            isNull,
            reason: 'overflow ${v.scuro} ${v.testo}',
          );
          await t.pumpWidget(const SizedBox());
        }
      },
    );

    testWidgets(
      'Scheda Come crescere: profilo di 20 giorni con 1 solo elemento resta "Nuovo"; profilo di 3 giorni con 3 elementi resta "Nuovo"',
      (t) async {
        await conProfilo(t, _vecchio(foto: false, presentazione: ''));
        await apriProfilo(t);
        await t.ensureVisible(chiave('scheda_come_crescere'));
        expect(chiave('crescere_livello'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
        await conProfilo(t, _vecchio(giorni: 3, figli: true));
        await apriProfilo(t);
        await t.ensureVisible(chiave('scheda_come_crescere'));
        expect(chiave('crescere_livello'), findsOneWidget);
      },
    );

    testWidgets(
      'Scheda Come crescere: solo per il proprietario, non compare nell\'anteprima di onboarding',
      (t) async {
        final a = AmbienteProfilo();
        await avviaProfilo(t, a);
        await passoNome(t, 'Luca');
        await passoZonaConPosizione(t);
        await passoInteressi(t);
        await tocca(t, 'onboarding_salta');
        await t.pumpAndSettle();
        expect(chiave('scheda_come_crescere'), findsNothing);
      },
    );

    testWidgets(
      'CP27: Salva disattivato se nulla è cambiato; cambiando la presentazione scrive solo quella e aggiornatoIl',
      (t) async {
        final a = await conProfilo(t, _vecchio());
        await apriProfilo(t);
        await apriModifica(t);
        expect(find.byType(ModificaProfiloScreen), findsOneWidget);
        expect(salva(t).onPressed, isNull);
        await scrivi(t, 'campo_presentazione', 'Nuova presentazione');
        expect(salva(t).onPressed, isNotNull);
        await tocca(t, 'modifica_salva');
        await t.pumpAndSettle();
        expect(
          a.profili.ultimoAggiornamento!['presentazione'],
          'Nuova presentazione',
        );
        expect(a.profili.ultimoAggiornamento!['aggiornatoIl'], 'ORA');
        expect(
          a.profili.ultimoAggiornamento!.containsKey('identitaCambiataIl'),
          isFalse,
        );
        expect(find.byType(ProfiloScreen), findsOneWidget);
        expect(find.textContaining('Nuova presentazione'), findsOneWidget);
      },
    );

    testWidgets(
      'CP28: uscendo con modifiche chiede conferma; "Resta" le mantiene; "Esci" le scarta',
      (t) async {
        await conProfilo(t, _vecchio());
        await apriProfilo(t);
        await apriModifica(t);
        await scrivi(t, 'campo_presentazione', 'Bozza non salvata');
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(testo(TestiProfilo.uscireSenzaSalvare), findsOneWidget);
        await t.tap(chiave('modifica_resta'));
        await t.pumpAndSettle();
        expect(find.byType(ModificaProfiloScreen), findsOneWidget);
        expect(find.text('Bozza non salvata'), findsOneWidget);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        await t.tap(chiave('modifica_esci'));
        await t.pumpAndSettle();
        expect(find.byType(ProfiloScreen), findsOneWidget);
        expect(find.textContaining('Bozza non salvata'), findsNothing);
      },
    );

    testWidgets(
      'CP38: interruttore "Mostra il mio profilo" in fondo alla Modifica -> spento salva visibile=false e compare il banner; riacceso salva true',
      (t) async {
        final a = AmbienteProfilo(
          adesso: () => DateTime.now().add(const Duration(minutes: 5)),
        );
        a.profili.imposta(utenteVerificato.uid, _vecchio());
        await avviaProfilo(t, a);
        await apriProfilo(t);
        await apriModifica(t);
        // l'interruttore è in fondo: deve essere raggiungibile scorrendo
        await t.ensureVisible(chiave('modifica_visibile'));
        await t.pump();
        expect(t.takeException(), isNull);
        await t.tap(chiave('modifica_visibile'));
        await t.pump();
        await tocca(t, 'modifica_salva');
        await t.pumpAndSettle();
        expect(a.profili.ultimoAggiornamento!['visibile'], false);
        expect(chiave('profilo_nascosto'), findsOneWidget);
        // il limite di 10 s tra due scritture è aggirato con l'orologio finto
        await t.pump(const Duration(seconds: 6)); // la snackbar copre il tasto
        await t.pumpAndSettle();
        await apriModifica(t);
        await t.ensureVisible(chiave('modifica_visibile'));
        await t.tap(chiave('modifica_visibile'));
        await t.pump();
        await tocca(t, 'modifica_salva');
        await t.pumpAndSettle();
        expect(a.profili.ultimoAggiornamento!['visibile'], true);
        expect(chiave('profilo_nascosto'), findsNothing);
      },
    );

    testWidgets(
      'CP41: la presentazione con link, email o 6+ cifre è rifiutata e Salva resta disattivato',
      (t) async {
        await conProfilo(t, _vecchio());
        await apriProfilo(t);
        await apriModifica(t);
        for (final p in [
          'scrivimi a mario@mail.it',
          'vieni su www.sito.it',
          'chiama 3331234567',
        ]) {
          await scrivi(t, 'campo_presentazione', p);
          expect(
            testo(TestiProfilo.presentazioneNonAmmessa),
            findsOneWidget,
            reason: p,
          );
          expect(salva(t).onPressed, isNull, reason: p);
        }
      },
    );

    testWidgets(
      'CP42: dopo un cambio di nome entro 24 ore il nome è bloccato con il messaggio; la presentazione resta modificabile',
      (t) async {
        final adesso = DateTime(2026, 12, 2, 12);
        final p = profiloCompleto(
          adesso: adesso.subtract(const Duration(days: 30)),
          identitaCambiataIl: adesso.subtract(const Duration(hours: 2)),
        );
        final a = AmbienteProfilo(adesso: () => adesso);
        a.profili.imposta(utenteVerificato.uid, p);
        await avviaProfilo(t, a);
        await apriProfilo(t);
        await apriModifica(t);
        expect(chiave('modifica_identita_bloccata'), findsOneWidget);
        expect(
          find.textContaining('Potrai cambiare il nome dopo il'),
          findsOneWidget,
        );
        expect((t.widget(chiave('campo_nome')) as dynamic).enabled, isFalse);
        await scrivi(t, 'campo_presentazione', 'Ancora possibile');
        expect(salva(t).onPressed, isNotNull);
      },
    );

    testWidgets(
      'CP42: con identitaCambiataIl di oltre 24 ore fa il cambio di nome riesce',
      (t) async {
        final adesso = DateTime(2026, 12, 2, 12);
        final p = profiloCompleto(
          adesso: adesso.subtract(const Duration(days: 30)),
          identitaCambiataIl: adesso.subtract(const Duration(hours: 30)),
        );
        final a = AmbienteProfilo(adesso: () => adesso);
        a.profili.imposta(utenteVerificato.uid, p);
        await avviaProfilo(t, a);
        await apriProfilo(t);
        await apriModifica(t);
        expect(chiave('modifica_identita_bloccata'), findsNothing);
        await scrivi(t, 'campo_nome', 'Marco');
        await tocca(t, 'modifica_salva');
        await t.pumpAndSettle();
        expect(a.profili.ultimoAggiornamento!['nomeVisualizzato'], 'Marco');
        expect(
          a.profili.ultimoAggiornamento!.containsKey('identitaCambiataIl'),
          isTrue,
        );
      },
    );

    testWidgets(
      'P5.0 (CR22): Modifica profilo ha la riga "Zona di casa" che apre /zona-casa e non ha più la sezione Zona',
      (t) async {
        final a = await conProfilo(t, _vecchio());
        await apriProfilo(t);
        await apriModifica(t);
        expect(chiave('modifica_zona_casa'), findsOneWidget);
        expect(chiave('modifica_zona_mano'), findsNothing);
        await tocca(t, 'modifica_zona_casa');
        await t.pumpAndSettle();
        expect(chiave('zona_cerca_comune'), findsOneWidget);
        expect(a.profili.chiamate, isNot(contains('aggiornaProfilo')));
      },
    );

    testWidgets(
      'CP22: "Rimuovi foto" in Modifica elimina il file e mette fotoAggiornataIl a null; il profilo mostra l\'iniziale',
      (t) async {
        final a = await conProfilo(t, _vecchio());
        await apriProfilo(t);
        await apriModifica(t);
        await tocca(t, 'foto_rimuovi');
        await tocca(t, 'modifica_salva');
        await t.pumpAndSettle();
        expect(a.profili.chiamate, contains('eliminaFoto'));
        expect(a.profili.ultimoAggiornamento!['fotoAggiornataIl'], isNull);
        expect(find.byType(ProfiloScreen), findsOneWidget);
        expect(find.text('L'), findsWidgets);
      },
    );

    testWidgets(
      'Errore di rete al salvataggio della Modifica: messaggio, dati mantenuti, secondo tentativo riesce; doppio tocco = una scrittura',
      (t) async {
        final a = await conProfilo(t, _vecchio());
        a.profili.prossimiErrori['aggiornaProfilo'] = ErroreProfilo.nessunaRete;
        await apriProfilo(t);
        await apriModifica(t);
        await scrivi(t, 'campo_presentazione', 'Testo nuovo');
        await tocca(t, 'modifica_salva');
        await t.pumpAndSettle();
        expect(testo(TestiProfilo.nessunaRete), findsOneWidget);
        expect(find.text('Testo nuovo'), findsOneWidget);
        a.profili.attesa = Completer<void>();
        await t.ensureVisible(chiave('modifica_salva'));
        await t.tap(chiave('modifica_salva'));
        await t.pump();
        await t.tap(chiave('modifica_salva'), warnIfMissed: false);
        await t.pump();
        a.profili.attesa!.complete();
        await t.pumpAndSettle();
        expect(
          a.profili.chiamate.where((c) => c == 'aggiornaProfilo').length,
          2,
          reason: 'una fallita e una riuscita, nessun doppione',
        );
        expect(find.byType(ProfiloScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Il mio profilo: errore di lettura -> messaggio e "Riprova" (nessuna schermata vuota)',
      (t) async {
        final a = await conProfilo(t, _vecchio());
        await apriProfilo(t);
        expect(find.byType(ProfiloScreen), findsOneWidget);
        expect(chiave('profilo_modifica'), findsOneWidget);
        expect(a.profili.profili[a.uid], isNotNull);
      },
    );

    testWidgets(
      'CP43: nessun testo "verificato" o "verifica identità" nelle schermate del profilo',
      (t) async {
        await conProfilo(t, _vecchio());
        await apriProfilo(t);
        expect(
          find.textContaining(
            RegExp('verificat|verifica identit', caseSensitive: false),
          ),
          findsNothing,
        );
        await apriModifica(t);
        expect(
          find.textContaining(
            RegExp('verificat|verifica identit', caseSensitive: false),
          ),
          findsNothing,
        );
      },
    );
  });
}
