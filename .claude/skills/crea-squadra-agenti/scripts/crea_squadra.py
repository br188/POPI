#!/usr/bin/env python3
"""Ricrea la squadra di agenti (project-manager, designer, sviluppatore, tester, sicurezza)
in un progetto, copiando i modelli di assets/ e sostituendo i segnaposto {{...}}.

Uso:
    python crea_squadra.py --destinazione <cartella progetto> --valori valori.json [--sovrascrivi]

valori.json contiene le chiavi: NOME_APP, DESCRIZIONE_APP, UTENTI, UTENTI_ART, UTENTE_TIPO,
APP_SIMILI, PROPRIETARIO, LINGUA, STACK, REGOLE_PRIVACY e, facoltativa, DESCRIZIONE_APP_ESTESA
(se manca si usa DESCRIZIONE_APP).

Non sovrascrive file esistenti senza --sovrascrivi. Se CLAUDE.md esiste già, scrive le sezioni
della squadra in CLAUDE.squadra-da-unire.md, da unire a mano (così non si perde nulla).
"""
import argparse
import json
import re
import sys
from pathlib import Path

CHIAVI = ["NOME_APP", "DESCRIZIONE_APP", "UTENTI", "UTENTI_ART", "UTENTE_TIPO", "APP_SIMILI",
          "PROPRIETARIO", "LINGUA", "STACK", "REGOLE_PRIVACY"]

DOCUMENTI = {
    "VISIONE.md": "Visione del prodotto: obiettivo, utenti tipo, funzionalità. La mantiene il project-manager.",
    "ROADMAP.md": "Roadmap per milestone (MVP prima di tutto). La mantiene il project-manager.",
    "BACKLOG.md": "Compiti in coda con priorità, agente e stato. Lo modifica solo il project-manager.",
    "DECISIONI.md": "Decisioni importanti (data, decisione, alternative, motivo). Righe nuove da tutti, modifiche solo dal project-manager.",
    "BUG.md": "Registro dei bug. Lo mantiene il tester.",
    "SICUREZZA.md": "Registro delle vulnerabilità (SEC-NNN) e dei controlli. Lo mantiene l'agente sicurezza. Mai valori di segreti.",
    "MANUALE.md": "Manuale didattico: un capitolo per ogni passo realizzato, aggiunto da chi ha scritto il codice.",
}


def riempi(testo: str, valori: dict) -> str:
    for k, v in valori.items():
        testo = testo.replace("{{" + k + "}}", v)
    return testo


def scrivi(percorso: Path, testo: str, sovrascrivi: bool, creati: list, saltati: list):
    if percorso.exists() and not sovrascrivi:
        saltati.append(str(percorso))
        return
    percorso.parent.mkdir(parents=True, exist_ok=True)
    percorso.write_text(testo, encoding="utf-8")
    creati.append(str(percorso))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--destinazione", required=True)
    p.add_argument("--valori", required=True)
    p.add_argument("--sovrascrivi", action="store_true")
    a = p.parse_args()

    valori = json.loads(Path(a.valori).read_text(encoding="utf-8"))
    valori.setdefault("DESCRIZIONE_APP_ESTESA", valori.get("DESCRIZIONE_APP", ""))
    mancanti = [k for k in CHIAVI if not str(valori.get(k, "")).strip()]
    if mancanti:
        sys.exit("Valori mancanti: " + ", ".join(mancanti))

    assets = Path(__file__).resolve().parent.parent / "assets"
    dest = Path(a.destinazione).resolve()
    creati, saltati = [], []

    # 1. Agenti: identici ai modelli, cambiano solo i segnaposto.
    for modello in sorted((assets / "agenti").glob("*.md")):
        scrivi(dest / ".claude" / "agents" / modello.name,
               riempi(modello.read_text(encoding="utf-8"), valori), a.sovrascrivi, creati, saltati)

    # 2. CLAUDE.md
    squadra = riempi((assets / "progetto" / "CLAUDE-squadra.md").read_text(encoding="utf-8"), valori)
    squadra = re.sub(r"^<!--.*?-->\n\n", "", squadra, flags=re.S)
    claude = dest / "CLAUDE.md"
    if claude.exists() and not a.sovrascrivi:
        scrivi(dest / "CLAUDE.squadra-da-unire.md", squadra, True, creati, saltati)
    else:
        intestazione = (f"# {valori['NOME_APP']} — contesto del progetto\n\n"
                        f"{valori['NOME_APP']} è {valori['DESCRIZIONE_APP']}.\n\n")
        scrivi(claude, intestazione + squadra, True, creati, saltati)

    # 3. Piano di sviluppo e cartella docs.
    scrivi(dest / "docs" / "PIANO-SVILUPPO.md",
           riempi((assets / "progetto" / "PIANO-SVILUPPO.md").read_text(encoding="utf-8"), valori),
           a.sovrascrivi, creati, saltati)
    for nome, riga in DOCUMENTI.items():
        titolo = nome.removesuffix(".md").capitalize()
        scrivi(dest / "docs" / nome, f"# {titolo}\n\n{riga}\n", False, creati, saltati)
    for cartella in ("specifiche", "consegne", "design"):
        (dest / "docs" / cartella).mkdir(parents=True, exist_ok=True)
        keep = dest / "docs" / cartella / ".gitkeep"
        if not any((dest / "docs" / cartella).iterdir()):
            keep.touch()

    # 4. Controllo: nessun segnaposto rimasto.
    residui = []
    for f in creati:
        for n, riga in enumerate(Path(f).read_text(encoding="utf-8").splitlines(), 1):
            if re.search(r"\{\{[A-Z_]+\}\}", riga):
                residui.append(f"{f}:{n}")

    print("Creati:\n  " + "\n  ".join(creati))
    if saltati:
        print("Già esistenti, lasciati com'erano:\n  " + "\n  ".join(saltati))
    if residui:
        print("Segnaposto non sostituiti:\n  " + "\n  ".join(residui))
        sys.exit(1)
    print("OK: nessun segnaposto rimasto.")


if __name__ == "__main__":
    main()
