# POPI

App social per papà: trova altri papà nella tua città, crea eventi, organizzati e chatta.

**Stack:** Flutter (Android + iOS) · Firebase · Riverpod

## Documentazione

- [Visione del prodotto](docs/VISIONE.md)
- [Roadmap](docs/ROADMAP.md) · [Backlog](docs/BACKLOG.md) · [Decisioni](docs/DECISIONI.md)
- [Bug](docs/BUG.md)
- [Manuale passo-passo](docs/MANUALE.md)
- [Contesto per gli agenti](CLAUDE.md)

## Avvio in sviluppo (Firebase Emulator Suite)

Serve Flutter 3.50 e `firebase-tools` (con Java). Nessun account Firebase: si usa il
progetto dimostrativo `demo-popi`, che esiste solo sugli emulatori.

```bash
flutter pub get
firebase emulators:start --project demo-popi --only auth,firestore   # interfaccia su http://127.0.0.1:4000
flutter run                                         # in un altro terminale
# dall'emulatore Android: flutter run --dart-define=HOST_EMULATORI=10.0.2.2
```

Guida completa passo passo (installazione, emulatori, percorso di prova): [docs/PROVA-IN-LOCALE.md](docs/PROVA-IN-LOCALE.md).

Verifiche: `flutter analyze`, `flutter test`, `flutter build web`.
Dettagli nel [manuale](docs/MANUALE.md) (capitoli P0.5, P0.7, P0.11).

## Squadra di agenti (Claude Code)

| Agente | Ruolo |
|---|---|
| `@project-manager` | Specifiche, criteri di accettazione, roadmap, decisioni per Bruno |
| `@front-end` | Stile grafico, schermate, componenti, accessibilità |
| `@back-end` | Firestore, autenticazione, repository, geohash, regole, Cloud Functions |
| `@tester` | Test e verdetto accettabile / non accettabile |
| `@security` | Revisione sicurezza e GDPR, verdetto sicura / da correggere |

### Come partire

Apri una sessione Claude Code (web o locale) su questo repository e scrivi, ad esempio:

1. `@project-manager definisci roadmap e MVP partendo da docs/VISIONE.md e scrivi la specifica della registrazione`
2. `@back-end prepara modello dati, regole e repository della specifica`
3. `@front-end realizza le schermate della specifica`
4. `@tester verifica la funzionalità` e `@security rivedi la modifica`

Gli agenti lavorano su branch e aprono pull request: il merge su `main` lo approvi tu.
