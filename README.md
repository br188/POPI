# POPI

App social per papà: trova altri papà nella tua città, crea eventi, organizzati e chatta.

**Stack:** Flutter (Android + iOS) · Firebase · Riverpod

## Documentazione

- [Visione del prodotto](docs/VISIONE.md)
- [Roadmap](docs/ROADMAP.md) · [Backlog](docs/BACKLOG.md) · [Decisioni](docs/DECISIONI.md)
- [Bug](docs/BUG.md)
- [Manuale passo-passo](docs/MANUALE.md)
- [Contesto per gli agenti](CLAUDE.md)

## Squadra di agenti (Claude Code)

| Agente | Ruolo |
|---|---|
| `@project-manager` | Progettazione, specifiche, roadmap, coordinamento |
| `@designer` | Front end: design system, schermate, widget |
| `@sviluppatore` | Backend Flutter + Firebase, logica, sicurezza |
| `@tester` | Verifica funzionalità, test, segnalazione bug |

### Come partire

Apri una sessione Claude Code (web o locale) su questo repository e scrivi, ad esempio:

1. `@project-manager definisci roadmap e MVP partendo da docs/VISIONE.md e scrivi la specifica della registrazione`
2. `@designer proponi le direzioni visive`
3. `@sviluppatore crea il progetto Flutter e configura Firebase seguendo CLAUDE.md`
4. `@tester verifica la funzionalità di registrazione`

Gli agenti lavorano su branch e aprono pull request: il merge su `main` lo approvi tu.
